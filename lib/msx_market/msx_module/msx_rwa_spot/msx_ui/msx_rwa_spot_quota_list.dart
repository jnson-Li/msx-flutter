import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_title.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_controller/msx_rwa_spot_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_item.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_list_header.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_popup_item.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_widgets/msx_quote_list_placeholder.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// RWA 现货单个板块的列表。点击进入共用 K 线页，市场类型为 stock。
class MSXRwaSpotQuotaList extends StatefulWidget {
  const MSXRwaSpotQuotaList({
    super.key,
    required this.index,
    required this.tabBean,
    this.isPopup = false,
    this.inputKey,
    this.pageTag,
    this.onSymbolSelected,
  });

  final int index;
  final MSXQuotaItemModel tabBean;

  /// 弹层内点击回传交易对，长按收藏只留在行情页。
  final bool isPopup;
  final String? inputKey;

  /// 行情页 controller 标签，用来接收同一页的 tickers 推送。
  final String? pageTag;
  final ValueChanged<String>? onSymbolSelected;

  @override
  State<MSXRwaSpotQuotaList> createState() => _MSXRwaSpotQuotaListState();
}

class _MSXRwaSpotQuotaListState extends State<MSXRwaSpotQuotaList>
    with TickerProviderStateMixin {
  /// 收藏气泡打开时高亮对应行，关掉气泡后清除。
  int? _pressedIndex;
  TabController? _subplateController;

  String get _controllerTag =>
      'rwa_spot_quota_${widget.inputKey ?? 'main'}_${widget.index}_${widget.tabBean.id}';

  MSXRwaSpotQuotaListController get _listController =>
      Get.find<MSXRwaSpotQuotaListController>(tag: _controllerTag);

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MSXRwaSpotQuotaListController>(tag: _controllerTag)) {
      Get.put(
        MSXRwaSpotQuotaListController(
          tabBean: widget.tabBean,
          index: widget.index,
          pageTag: widget.pageTag,
        ),
        tag: _controllerTag,
      );
    }
    final subplateCount = _listController.subplates.length;
    if (subplateCount > 0) {
      _subplateController = TabController(length: subplateCount, vsync: this);
    }
  }

  @override
  void dispose() {
    _subplateController?.dispose();
    if (Get.isRegistered<MSXRwaSpotQuotaListController>(tag: _controllerTag)) {
      Get.delete<MSXRwaSpotQuotaListController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_listController.subplates.isNotEmpty) _buildSubplates(context),
        Expanded(
          child: GetBuilder<MSXRwaSpotQuotaListController>(
            tag: _controllerTag,
            id: MSXRwaSpotQuotaListController.listUpdate,
            builder: (controller) {
              final showSkeleton =
                  controller.isLoading && controller.listData.isEmpty;
              // 加载时保留名称/最新价表头，骨架底色与普通现货弹层一致。
              return Column(
                children: [
                  MSXSpotQuotaListHeader(
                    isPopup: widget.isPopup,
                    sortTypeCallback: controller.sortData,
                  ),
                  Expanded(
                    child: showSkeleton
                        ? MSXSpotListSkeleton(
                            showTabHeader: false,
                            isPopup: widget.isPopup,
                          )
                        : SmartRefresher(
                            controller: controller.refreshController,
                            enablePullUp: false,
                            enablePullDown: true,
                            onRefresh: () => controller.refreshData(
                              force: true,
                              notifyPeers: true,
                            ),
                            child: controller.listData.isEmpty
                                ? MSXQuoteListPlaceholder(
                                    failed: controller.loadFailed,
                                    onRetry: () => controller.refreshData(
                                      force: true,
                                      notifyPeers: true,
                                    ),
                                  )
                                : _buildList(controller),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// 三级板块：和现货子板块一样用胶囊，点选后只过滤当前父板块下的交易对。
  /// 详情弹层底色是浮层色，这里不再单独铺页面底，避免二级 Tab 出一条色带。
  Widget _buildSubplates(BuildContext context) {
    final controller = _subplateController;
    if (controller == null) {
      return const SizedBox.shrink();
    }
    return Container(
      height: 36,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: widget.isPopup ? null : context.cvColors().bgFirst,
      child: SizedBox(
        height: 28,
        width: double.infinity,
        child: TabBar(
          dividerHeight: 0,
          indicatorWeight: 0,
          tabAlignment: TabAlignment.start,
          controller: controller,
          isScrollable: true,
          indicatorSize: TabBarIndicatorSize.label,
          indicator: BoxDecoration(
            color: context.cvColors().container,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          labelColor: context.cvColors().textFirst,
          labelStyle: context.cvColors().textFirst.s12W500,
          unselectedLabelColor: context.cvColors().textThird,
          unselectedLabelStyle: context.cvColors().textThird.s12W500,
          labelPadding: const EdgeInsets.only(right: 8),
          onTap: (index) {
            _listController.selectSubplate(index);
          },
          tabs: _listController.subplates
              .map((item) => msxQuotaCapsuleTab(item.name ?? ''))
              .toList(),
        ),
      ),
    );
  }

  /// 行情页保留 logo 和涨跌幅列；弹层改成收藏星，右侧最新价叠涨跌幅。
  Widget _buildList(MSXRwaSpotQuotaListController controller) {
    return ListView.builder(
      padding: EdgeInsets.only(
        bottom: widget.isPopup ? MediaQuery.paddingOf(context).bottom : 80,
      ),
      itemExtent: widget.isPopup ? 56 : 60,
      itemCount: controller.listData.length,
      itemBuilder: (context, index) {
        final MSXSpotQuotaListModel bean = controller.listData[index];
        if (widget.isPopup) {
          return MSXSpotQuotaPopupItem(
            bean: bean,
            index: index,
            controller: null,
            convertCoinUnit: controller.convertCoinUnit,
            showFavorite: true,
            onTap: () => _onItemTap(context, bean),
            onSelectOptional: () => _toggleFavorite(controller, bean),
          );
        }
        return MSXSpotQuotaItem(
          bean: bean,
          index: index,
          convertCoinUnit: controller.convertCoinUnit,
          highlighted: _pressedIndex == index,
          onLongPress: (details) =>
              _handleLongPress(context, index, details, bean),
          onTap: () => _onItemTap(context, bean),
        );
      },
    );
  }

  /// 弹层收藏星直接加入或取消当前 RWA 现货自选。
  void _toggleFavorite(
    MSXRwaSpotQuotaListController controller,
    MSXSpotQuotaListModel bean,
  ) {
    final symbol = bean.symbol;
    if (symbol == null || symbol.isEmpty) {
      return;
    }
    controller.changeOptional(symbol, type: bean.isOptional == true ? 1 : 0);
  }

  /// 弹层里只切换当前详情；行情页点击才进入 K 线。
  void _onItemTap(BuildContext context, MSXSpotQuotaListModel bean) {
    final selected = msxRwaPopupSymbol(widget.isPopup, bean.symbol);
    if (selected != null) {
      widget.onSymbolSelected?.call(selected);
      return;
    }
    _openDetail(context, bean);
  }

  /// RWA 现货详情与合约共用 MSXKLineMainPage，marketType 为 stock（11）。
  void _openDetail(BuildContext context, MSXSpotQuotaListModel bean) {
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

  /// 长按弹出收藏气泡。已收藏时再次点击改为取消，和现货行情列表一致。
  void _handleLongPress(
    BuildContext context,
    int index,
    LongPressStartDetails details,
    MSXSpotQuotaListModel bean,
  ) {
    final controller =
        Get.find<MSXRwaSpotQuotaListController>(tag: _controllerTag);
    final addedText = context.l10n().collect_success;
    final removedText = context.l10n().cancel_collect_success;
    final itemTop = details.globalPosition.dy - details.localPosition.dy;
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final statusBarHeight = window.viewPadding.top / window.devicePixelRatio;
    setState(() {
      _pressedIndex = index;
    });
    showSpotItemSelectedDialog(
      context: context,
      isOptionalPage: false,
      isAddOptional: bean.isOptional != true,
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
      final type = result[2] == true ? 0 : 1;
      controller.changeOptional(symbol, type: type).then((_) {
        XCMToast.success(type == 0 ? addedText : removedText);
      }).catchError((Object e, StackTrace s) {
        logger.e('RWA现货收藏失败 symbol=$symbol', error: e, stackTrace: s);
      });
    });
  }
}
