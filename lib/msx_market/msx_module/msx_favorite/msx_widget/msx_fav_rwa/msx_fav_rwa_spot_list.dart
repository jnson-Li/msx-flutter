import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_rwa_spot_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_edit_entrance_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_quota_shimmer_widget.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_rwa/msx_fav_rwa_empty_card.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_item.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_widgets/msx_edit_optional_page.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 行情自选里的 RWA 现货。空态可勾选推荐后批量添加，有数据时长按可取消或置顶。
class MSXFavRwaSpotList extends StatefulWidget {
  const MSXFavRwaSpotList({super.key, required this.index});

  final int index;

  @override
  State<MSXFavRwaSpotList> createState() => _MSXFavRwaSpotListState();
}

class _MSXFavRwaSpotListState extends State<MSXFavRwaSpotList>
    with AutomaticKeepAliveClientMixin, LifecycleAware, LifecycleMixin {
  late final MSXFavRwaSpotController controller;

  /// 收藏气泡打开时高亮对应行，关掉气泡后清除。
  int? _pressedIndex;
  final RefreshController _refreshController = RefreshController();

  @override
  void initState() {
    // LifecycleMixin 在 super.initState 里立刻派发 push。controller 必须先赋值，
    // 否则 onLifecycleEvent 访问 late 字段会直接红屏。
    controller = Get.isRegistered<MSXFavRwaSpotController>()
        ? Get.find<MSXFavRwaSpotController>()
        : Get.put(MSXFavRwaSpotController());
    super.initState();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
      case LifecycleEvent.visible:
        controller.startWsFollow();
        break;
      case LifecycleEvent.invisible:
      case LifecycleEvent.pop:
        controller.stopWsFollow();
        break;
      case LifecycleEvent.active:
      case LifecycleEvent.inactive:
        break;
    }
  }

  @override
  void dispose() {
    controller.stopWsFollow();
    _refreshController.dispose();
    if (Get.isRegistered<MSXFavRwaSpotController>()) {
      Get.delete<MSXFavRwaSpotController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return GetBuilder<MSXFavRwaSpotController>(
      key: ValueKey(widget.index),
      id: MSXFavRwaSpotController.listUpdate,
      builder: (controller) {
        // 推荐卡片只留出二级 Tab。失败、暂无数据和已收藏列表都保留排序表头。
        final recommend = !controller.isWaiting &&
            controller.isOptionalEmpty &&
            controller.listData.isNotEmpty;
        final showHeader = !controller.isWaiting && !recommend;
        // 美股总览头部高过一屏时，NestedScrollView 给正文的高度会小于表头。
        // 表头和列表放进同一个滚动视图，剩余高度不够时不再把 Column 撑出底部。
        // 二级 Tab（现货/合约）盖在这一行上，下拉刷新必须从它下方开始，
        // 与加密货币自选一致：顶部固定行（编辑入口或 40 空位）放在刷新区之外，
        // 用 Padding 而不是 Column，避免正文高度不足时 RenderFlex 溢出。
        const fixedTop = 36.0;
        const emptyTop = 40.0;
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: showHeader ? fixedTop : emptyTop),
              child: SmartRefresher(
                controller: _refreshController,
                enablePullUp: false,
                enablePullDown: true,
                onRefresh: () async {
                  // 文案在 await 之前取出，避免跨异步间隙使用 context。
                  final failedText = context.l10n().quota_data_load_failed;
                  // 只看本次调用自己的结果，不读控制器上的共享标志：
                  // 两次刷新重叠时，共享标志会被后发起的那次改写。
                  final result = await controller.refreshData();
                  if (!mounted) {
                    return;
                  }
                  switch (result) {
                    case MSXRwaFuturesRefreshResult.success:
                      _refreshController.refreshCompleted();
                      break;
                    case MSXRwaFuturesRefreshResult.failure:
                      // 有旧列表时页面不会切到失败空态，额外提示一次，
                      // 避免用户误以为已经刷新成功。
                      _refreshController.refreshFailed();
                      if (controller.listData.isNotEmpty) {
                        XCMToast.error(failedText);
                      }
                      break;
                    case MSXRwaFuturesRefreshResult.cancelled:
                      // 被更新的刷新取代：结果由那一次负责展示，这里不提示失败，
                      // 但仍要结束本次下拉，否则刷新头会一直停在刷新中。
                      _refreshController.refreshCompleted();
                      break;
                  }
                },
                child: CustomScrollView(
                  slivers: [
                    // 排序表头吸顶：列表滚动时固定在二级 Tab 下方，和 RWA 现货、合约行情页一致。
                    // 背景不透明，避免列表行从表头下方透出。
                    if (showHeader)
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: MSXQuotaPinnedHeaderDelegate(
                          height: 36,
                          color: context.cvColors().bgFirst,
                          child: MSXFavListHeader(
                            sortTypeCallback: controller.sortList,
                          ),
                        ),
                      ),
                    ..._contentSlivers(controller),
                  ],
                ),
              ),
            ),
            if (showHeader)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: MSXFavEditEntranceWidget(
                  index: MSXEditOptionalTabIndex.rwaSpot,
                ),
              ),
          ],
        );
      },
    );
  }

  /// 失败显示断网空态，成功但没有收藏和推荐时显示暂无数据。
  List<Widget> _contentSlivers(MSXFavRwaSpotController controller) {
    if (controller.isWaiting) {
      return [
        msxFavFillSliver(child: const MSXFavQuotaShimmerWidget()),
      ];
    }
    if (controller.loadFailed && controller.listData.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MSXQuoteListPlaceholder(
            failed: true,
            onRetry: () {
              controller.refreshData();
            },
          ),
        ),
      ];
    }
    if (controller.isOptionalEmpty && controller.listData.isNotEmpty) {
      return [
        SliverToBoxAdapter(
          child: _MSXFavRwaSpotEmpty(controller: controller),
        ),
      ];
    }
    if (controller.listData.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MSXQuoteListPlaceholder(
            failed: false,
            onRetry: () {
              controller.refreshData();
            },
          ),
        ),
      ];
    }
    return [_listSliver(controller)];
  }

  Widget _listSliver(MSXFavRwaSpotController controller) {
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 80),
      sliver: SliverFixedExtentList(
        itemExtent: 60,
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final bean = controller.listData[index];
            return MSXSpotQuotaItem(
              bean: bean,
              index: index,
              convertCoinUnit: controller.convertCoinUnit,
              highlighted: _pressedIndex == index,
              onTap: () => _openDetail(bean),
              onLongPress: (details) =>
                  _handleLongPress(context, index, details, bean),
            );
          },
          childCount: controller.listData.length,
        ),
      ),
    );
  }

  /// RWA 现货详情与合约共用 MSXKLineMainPage，marketType 为 stock（11）。
  void _openDetail(MSXSpotQuotaListModel bean) {
    final symbol = bean.symbol;
    if (symbol == null || symbol.isEmpty) {
      return;
    }
    context.push(
      MSXRouterManifest.kLineMainPage(
        type: MSXKlineMarketType.stock,
        symbol: symbol,
        initPrice: bean.close ?? '--',
      ),
    );
  }

  /// 自选长按：取消收藏、置顶、进入编辑页。
  void _handleLongPress(
    BuildContext context,
    int index,
    LongPressStartDetails details,
    MSXSpotQuotaListModel bean,
  ) {
    final removedText = context.l10n().cancel_collect_success;
    final router = GoRouter.of(context);
    final itemTop = details.globalPosition.dy - details.localPosition.dy;
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final statusBarHeight = window.viewPadding.top / window.devicePixelRatio;
    setState(() {
      _pressedIndex = index;
    });
    showSpotItemSelectedDialog(
      context: context,
      isOptionalPage: true,
      symbol: bean.symbol,
      top: itemTop - statusBarHeight,
    ).then((value) {
      if (mounted) {
        setState(() {
          _pressedIndex = null;
        });
      }
      if (value == null || !mounted) {
        return;
      }
      final result = value['item'] as List<dynamic>;
      final symbol = result[0] as String? ?? '';
      final action = result[1];
      if (action == 1) {
        controller.top(symbol);
        return;
      }
      if (action == 2) {
        controller.remove(symbol).then((_) {
          XCMToast.success(removedText);
        }).catchError((Object e, StackTrace s) {
          logger.e('RWA现货自选取消失败 symbol=$symbol', error: e, stackTrace: s);
        });
        return;
      }
      if (action != 3) {
        return;
      }
      router.push(
        MSXRouterManifest.editOptionalPage(
          index: MSXEditOptionalTabIndex.rwaSpot,
        ),
      );
    });
  }

  @override
  bool get wantKeepAlive => true;
}

class _MSXFavRwaSpotEmpty extends StatefulWidget {
  const _MSXFavRwaSpotEmpty({required this.controller});

  final MSXFavRwaSpotController controller;

  @override
  State<_MSXFavRwaSpotEmpty> createState() => _MSXFavRwaSpotEmptyState();
}

class _MSXFavRwaSpotEmptyState extends State<_MSXFavRwaSpotEmpty> {
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final screenWidth = MediaQuery.of(context).size.width;
    const spacing = MSXUIConstants.px_8;
    const hPadding = MSXUIConstants.px_16;
    final itemWidth = (screenWidth - hPadding * 2 - spacing) / 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(hPadding),
          shrinkWrap: true,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: itemWidth / MSXUIConstants.px_86,
          ),
          itemCount: controller.listData.length,
          itemBuilder: (context, index) {
            final bean = controller.listData[index];
            final symbol = bean.symbol ?? '';
            final selected =
                controller.addToOptionalSymbolList.contains(symbol);
            return MSXFavRwaEmptyCard(
              title: bean.baseCurrencyDisplayName ?? '',
              quote: bean.quoteCurrency?.toUpperCase(),
              price: bean.close ?? '--',
              change: bean.cr,
              selected: selected,
              logo: bean.logo,
              baseCurrency: bean.baseCurrency,
              onTap: () {
                setState(() {
                  if (selected) {
                    controller.addToOptionalSymbolList.remove(symbol);
                  } else if (symbol.isNotEmpty) {
                    controller.addToOptionalSymbolList.add(symbol);
                  }
                });
              },
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: hPadding),
          child: MSXCommonButton(
            height: 40,
            btnStyle: MSXCommonButtonStyle.black,
            enableBackgroundColor: context.cvColors().btnPrimary,
            enableTextColor: context.cvColors().textInverseMain,
            borderRadius: MSXUIConstants.radius999,
            textStyle: context.cvColors().textInverseMain.s14W500,
            context.l10n().add_to_custom,
            onTap: controller.addSelected,
          ),
        ),
        const SizedBox(height: MSXUIConstants.px_12),
      ],
    );
  }
}
