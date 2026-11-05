import 'dart:async';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_widget/msx_fav_on_chain/msx_fav_on_chain_list.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_main_on_chain_quota_logic.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_list/msx_on_chain_quota_list.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_quota_shimmer_widget.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_quota/msx_track/msx_quota_main_tracker.dart';

class MSXMainOnChainQuotaPage extends StatefulWidget {
  const MSXMainOnChainQuotaPage({
    super.key,
    this.tag = "chain_quota_normal",
    this.isPopup = false,
    this.clickSymbolCallback,
  });

  final String tag;
  final bool isPopup;
  final ValueChanged<MSXOnChainQuotaModel>? clickSymbolCallback;

  @override
  State<MSXMainOnChainQuotaPage> createState() =>
      MSX_MainOnChainQuotaPageState();
}

class MSX_MainOnChainQuotaPageState extends State<MSXMainOnChainQuotaPage>
    with
        TickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin {
  late MSXMainOnChainQuotaLogic logic;

  late TabController _chainTabController;
  late StreamSubscription _marketTabSubscription;
  Worker? chanListWorker;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  @override
  void initState() {
    MSXOnChainTracker.trackNormalEvent(
        widget.isPopup ? 'OnChain币对选择页初始化' : 'OnChain行情页初始化');
    super.initState();

    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;

    if (Get.isRegistered<MSXMainOnChainQuotaLogic>(tag: widget.tag)) {
      logic = Get.find<MSXMainOnChainQuotaLogic>(tag: widget.tag);
    } else {
      logic = Get.put(MSXMainOnChainQuotaLogic(), tag: widget.tag);
    }

    _chainTabController = TabController(length: 1, vsync: this);

    _marketTabSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen(
      (event) {
        if (widget.isPopup) {
          return;
        }
        if (event.firstTab == "onChain") {
          if (event.secondTab == "all" && _chainTabController.length > 0) {
            int index = 0;
            MSXChainListModel? allChain;
            if (mounted) {
              allChain = MSXChainListModel.allChain(context);
            }
            index = logic.chainList.indexWhere((e) {
              return allChain != null && e.chainName == allChain.chainName;
            });
            if (index == -1) {
              return;
            }
            _changeSelectedChain(index);
          }
        }
      },
    );

    chanListWorker?.dispose();
    chanListWorker = ever(logic.chainList, (List<MSXChainListModel> chainList) {
      onChainLog(
          "[OnChainQuotaPage] isPopup: ${widget.isPopup}, build - 监听到链配置数据，TabBarController长度 => 旧：${_chainTabController.length} 新：${chainList.length}",
          tag: "OnChainUI");
      if (mounted &&
          chainList.isNotEmpty &&
          _chainTabController.length != chainList.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() {
              int initialIndex = 0;
              if (chainList.isNotEmpty) {
                for (int i = 0; i < chainList.length; i++) {
                  if (chainList[i].isMSXChain) {
                    initialIndex = i;
                    break;
                  }
                }
              }
              _chainTabController.removeListener(_tabBarControllerListen);
              _chainTabController.dispose();
              _chainTabController = TabController(
                length: chainList.length,
                initialIndex: initialIndex,
                vsync: this,
              );
              _chainTabController.addListener(_tabBarControllerListen);
            });
          }
        });
      }
    });

    // 初始化数据
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Future.wait([
          logic.getChainList(context: context, isPopup: widget.isPopup),
          logic.getPlateList(context: context, isPopup: widget.isPopup),
        ]).then((_) {
          if (!mounted) {
            return;
          }
          logic.processConfigData(context: context, isPopup: widget.isPopup);
        });
      }
    });
  }

  void _tabBarControllerListen() {
    if (!widget.isPopup) {
      return;
    }
    if (!_chainTabController.indexIsChanging &&
        _chainTabController.index == 0) {
      eventBus.fire(MSXOnChainFavLoadEvent());
    }
  }

  /// 切换网络
  void _changeSelectedChain(int index) {
    String? selectedChain = '';
    if (index > 0 && logic.chainList.length > index) {
      selectedChain = logic.chainList[index].dispChainName;
    }
    MSXOnChainTracker.trackButtonClick(
      'OnChain网络切换',
      extraData: {
        'selectedIndex': index,
        'chain': selectedChain,
      },
    );
    logic.chainSelectedIndex.value = index;
    _chainTabController.animateTo(index, duration: Duration.zero);
  }

  @override
  void dispose() {
    MSXOnChainTracker.trackNormalEvent(
        widget.isPopup ? 'OnChain币对选择页销毁' : 'OnChain行情页销毁');

    // 页面销毁时上报停留时长
    _trackStayTime();

    chanListWorker?.dispose();
    _chainTabController.removeListener(_tabBarControllerListen);
    _chainTabController.dispose();
    _marketTabSubscription.cancel();
    Get.delete<MSXMainOnChainQuotaLogic>(tag: widget.tag);
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (widget.isPopup) {
      return;
    }

    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXQuotaMainTracker.trackQuotaStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'OnChain',
      );
      _visibleTimestamp = null;
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (widget.isPopup) {
      return;
    }
    MSXOnChainTracker.trackPageView('OnChain行情页生命周期: $event');
    onChainLog('[OnChainQuotaPage] LifecycleEvent: ${event.name}',
        tag: 'OnChainUI');

    switch (event) {
      case LifecycleEvent.push:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.pop:
        _trackStayTime();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return VisibilityDetector(
      key: const Key('on_chain_quota_page'),
      onVisibilityChanged: (VisibilityInfo info) {
        // 当页面可见性变化时更新状态
        if (info.visibleFraction > 0.5) {
          // 页面超过50%可见时认为可见
          _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        } else {
          // 页面不可见时
          _trackStayTime();
        }
      },
      child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: _getBody(context),
      ),
    );
  }

  Widget _getBody(BuildContext context) {
    return Obx(() {
      onChainLog(
          "[OnChainQuotaPage] isPopup: ${widget.isPopup}, build - tabs数量: ${logic.chainList.length}",
          tag: "OnChainUI");
      if (!Get.isRegistered<MSXMainOnChainQuotaLogic>(tag: widget.tag)) {
        onChainLog(
            "[OnChainQuotaPage] build - MSXMainOnChainQuotaLogic页面控制器未注册",
            tag: "OnChainUI");
        return const MSXSpotQuotaShimmerWidget();
      }

      if (logic.chainList.isEmpty || logic.plateList.isEmpty) {
        onChainLog(
            "[OnChainQuotaPage] isPopup: ${widget.isPopup}, build - tabs为空",
            tag: "OnChainUI");
        return const MSXSpotQuotaShimmerWidget();
      }

      if (_chainTabController.length != logic.chainList.length) {
        onChainLog(
            "[OnChainQuotaPage] isPopup: ${widget.isPopup}, build - TabController长度不匹配",
            tag: "OnChainUI");
        return const MSXSpotQuotaShimmerWidget();
      }

      onChainLog(
          "[OnChainQuotaPage] isPopup: ${widget.isPopup}, build - 准备渲染Column, TabController长度: ${_chainTabController.length}",
          tag: "OnChainUI");

      // 仅上报一次加载时长
      if (!_hasReportedLoadTime && _visibleTimestamp != null) {
        _hasReportedLoadTime = true;
        final endTime = DateTime.now().millisecondsSinceEpoch;
        final loadTimeDiff = endTime - _visibleTimestamp!;
        MSXQuotaMainTracker.trackQuotaLoadTime(
          subTab: 'OnChain',
          loadTimeDiff: loadTimeDiff,
        );
        onChainLog('[OnChainQuotaPage] 上报加载时长埋点: $loadTimeDiff ms',
            tag: 'OnChainUI');
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.isPopup) ...[
            _createTabBar(),
            SizedBox(height: widget.isPopup ? 1 : 0),
            Divider(color: context.cvColors().borderSubtle, height: 0.5),
          ],
          Expanded(child: _createListView()),
        ],
      );
    });
  }

  /// 第二层级展示内容
  /// 行情页：不展示，直接将一级榜单的TabBar作为第二层级展示内容；针对行情页，一级榜单的TabBar会增加链的选择入口
  /// 币对选择弹窗：链列表
  Widget _createTabBar() {
    return SizedBox(
      height: 44,
      width: MediaQuery.of(context).size.width,
      child: TabBar(
        dividerHeight: 0,
        tabAlignment: TabAlignment.start,
        controller: _chainTabController,
        isScrollable: true,
        indicatorWeight: 0,
        indicator: const MSXJCCustomIndicator(radius: 1),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        labelColor: context.cvColors().textFirst,
        labelStyle: context.cvColors().textFirst.s16W600,
        unselectedLabelColor: context.cvColors().textThird,
        unselectedLabelStyle: context.cvColors().textThird.s16W600,
        tabs: logic.chainList
            .map((chainModel) => Tab(
                  text: chainModel.isAll
                      ? context.l10n().on_chain_all_chain
                      : chainModel.dispChainName ?? '',
                  height: 44,
                ))
            .toList(),
      ),
    );
  }

  /// 列表组件
  Widget _createListView() {
    return ExtendedTabBarView(
      physics: widget.isPopup ? null : const NeverScrollableScrollPhysics(),
      controller: _chainTabController,
      cacheExtent: 15,
      children: logic.chainList.map((chainModel) {
        if (chainModel.isOptional) {
          return MSXFavOnChainList(
            index: 0,
            sceneType: MSXSceneType.drawer,
            clickSymbolCallback: widget.clickSymbolCallback,
          );
        }
        return MSXOnChainQuotaListWidget(
          chainModel: chainModel,
          tag: widget.tag,
          sceneType: widget.isPopup ? MSXSceneType.drawer : MSXSceneType.normal,
          clickSymbolCallback: widget.clickSymbolCallback,
          isPopup: widget.isPopup,
          chainSelector: _createChainSelector(),
        );
      }).toList(),
    );
  }

  /// 链选择器
  /// 行情页面中将链整合成了选择器
  Widget? _createChainSelector() {
    if (widget.isPopup) {
      return null;
    }
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () async {
        int msxChainIndex = logic.chainList.indexWhere((e) => e.isMSXChain);
        int defaultIndex = logic.chainSelectedIndex.value ??
            (msxChainIndex >= 0 ? msxChainIndex : 0);
        int? index = await showItemChooseDialogV3(
          context,
          title: context.l10n().on_chain_select_chain,
          list: logic.chainList.map<String>((e) {
            return e.isAll
                ? context.l10n().on_chain_all_chain
                : e.dispChainName ?? "";
          }).toList(),
          imageItems: logic.chainList.map((e) {
            return MSXDialogImageItem(
              imageUrl: e.imageUrl ?? "",
              name: e.chainName ?? "",
            );
          }).toList(),
          selectedIndex: defaultIndex,
        );
        if (index != null && logic.chainSelectedIndex.value != index) {
          _changeSelectedChain(index);
        }
      },
      child: Container(
        alignment: Alignment.center,
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: context.cvColors().layerCard,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Obx(() {
              if (logic.chainList.isEmpty) {
                return const SizedBox();
              }
              int msxChainIndex = logic.chainList.indexWhere((e) => e.isMSXChain);
              int index = logic.chainSelectedIndex.value ??
                  (msxChainIndex >= 0 ? msxChainIndex : 0);
              var chain = logic.chainList[index];
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildImageWidget(chain),
                  const SizedBox(width: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 60,
                    ),
                    child: AutoSizeText(
                      chain.isAll
                          ? context.l10n().qutoa_all_name
                          : chain.dispChainName ?? "",
                      style: context.cvColors().textFirst.s12W500,
                      strutStyle: const StrutStyle(
                        forceStrutHeight: true,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      minFontSize: 8,
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(width: 4),
            context.walletDropDownImage()
          ],
        ),
      ),
    );
  }

  /// 构建图片Widget，支持网络图片和本地资源图片
  Widget _buildImageWidget(MSXChainListModel chain) {
    String imageUrl = chain.imageUrl ?? "";
    bool isNetImg = imageUrl.toLowerCase().startsWith("http") ||
        imageUrl.toLowerCase().startsWith("https");
    return Padding(
      padding: EdgeInsets.only(top: MSXQuotaConstants.sortTitleH),
      child: isNetImg
          ? CachedNetworkImage(
              imageUrl: imageUrl,
              width: 16,
              height: 16,
              fit: BoxFit.cover,
              placeholder: (context, url) => _buildPlaceholder(chain),
              errorWidget: (context, url, error) => _buildPlaceholder(chain),
            )
          : SvgPicture.asset(
              context.asset(imageUrl, noDark: true),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcATop,
              ),
            ),
    );
  }

  /// 占位图
  Widget _buildPlaceholder(MSXChainListModel chain) {
    String chainName = chain.chainName ?? "";
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: context.cvColors().bgDisable,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Center(
        child: Text(
          chainName.isNotEmpty ? chainName[0] : '',
          style: context.font9().copyWith(
              fontWeight: MSXFontWeightXT.regular,
              color: context.cvColors().textThird),
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
