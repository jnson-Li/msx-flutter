import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_tab_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_list_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/assets/msx_model/msx_asset_position_list_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

class MSXWalletChainPage extends ConsumerStatefulWidget {
  const MSXWalletChainPage({Key? key}) : super(key: key);

  @override
  ConsumerState<MSXWalletChainPage> createState() =>
      MSXWalletChainPageState();
}

class MSXWalletChainPageState extends ConsumerState<MSXWalletChainPage>
    with SingleTickerProviderStateMixin {
  final _controller = ScrollController(keepScrollOffset: false);
  late TabController _tabController;
  final MSXWalletChainController _mController =
      Get.find<MSXWalletChainController>();

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      final index = _tabController.index;
      switch (index) {
        case 0:
          setState(() {
            _mController.showAssetTab.value = true;
          });
          break;
        case 1:
          setState(() {
            _mController.showAssetTab.value = false;
          });
          break;
        default:
          break;
      }
    });
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'OnChain',
      );
      _visibleTimestamp = null;
    }
  }

  /// 上报加载时长
  void _trackLoadTime() {
    if (_mController.isWaitingLoad.value) return;
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXWalletMainTracker.trackWalletLoadTime(
        subTab: 'OnChain',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        FocusManager.instance.primaryFocus?.unfocus();
        break;
      case LifecycleEvent.active:
        _mController.onRefresh();
        break;
      case LifecycleEvent.inactive:
        FocusManager.instance.primaryFocus?.unfocus();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.blanceModel.value.coinCovert.value) {
      if (_mController.blanceModel.value.coinCovert.value.isNotEmpty) {
        _mController.blanceModel.value.coinCovert.value = next;
        _mController.getTotalAsset();
        _mController.getCoinConvertRateList();
      } else {
        _mController.blanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != _mController.blanceModel.value.fiatConvert.value) {
      if (_mController.blanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.blanceModel.value.fiatConvert.value = fiatNext;
        _mController.getTotalAsset();
        _mController.getCoinConvertRateList();
      } else {
        _mController.blanceModel.value.fiatConvert.value = fiatNext;
      }
    }

    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_ONCHAIN),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(
        () {
          _trackLoadTime();

          return GestureDetector(
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
            },
            child: Container(
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
              ),
              child: MSXKeepAliveWrapper(
                child: _mController.isWaitingLoad.value
                    ? const MSXWalletShimmerWidget(
                        rowNum: 2,
                      )
                    : Stack(
                        children: [
                          SmartRefresher(
                            controller: _mController.refreshController,
                            enablePullUp: false,
                            enablePullDown: true,
                            onRefresh: () {
                              _mController.onRefresh();
                            },
                            child: CustomScrollView(
                                controller: _controller,
                                slivers: <Widget>[
                                  SliverToBoxAdapter(
                                    child: Column(
                                      children: <Widget>[
                                        MSXWalletHeadWidget(
                                          type: WALLET_ONCHAIN,
                                          jubitWalletBalanceModel:
                                              _mController.blanceModel.value,
                                          changeAssetStatus: () {
                                            _mController.changeAssetStatus(
                                                !_mController.blanceModel.value
                                                    .isShowAsset.value);
                                          },
                                        ),
                                        const MSXWalletFunctionsWidget(
                                          type: WALLET_ONCHAIN,
                                        ),
                                        MSXCommonDividerLine(
                                            color: context
                                                .cvColors()
                                                .borderSubtle),
                                        MSXWalletTabWidget(
                                          tabController: _tabController,
                                          tabs: [
                                            context
                                                .l10n()
                                                .on_chain_kline_asset_label,
                                            context.l10n().my_position
                                          ],
                                          height: MSXUIConstants.px_44,
                                        ),
                                        const SizedBox(
                                          height: MSXUIConstants.px_8,
                                        ),
                                      ],
                                    ),
                                  ),
                                  SliverList(
                                      delegate: SliverChildBuilderDelegate(
                                          (BuildContext context, int index) {
                                    return Obx(() =>
                                        _mController.showAssetTab.value
                                            ? _itemAssetBuilder(
                                                context,
                                                index,
                                                _mController.blanceModel.value
                                                    .isShowAsset.value)
                                            : _itemPositionBuilder(
                                                context,
                                                index,
                                                _mController.blanceModel.value
                                                    .isShowAsset.value));
                                  },
                                          childCount:
                                              _mController.showAssetTab.value
                                                  ? _mController
                                                          .onChainAssetList
                                                          .isNotEmpty
                                                      ? (_mController
                                                          .onChainAssetList
                                                          .length)
                                                      : 1
                                                  : (_mController
                                                          .onChainPositionList
                                                          .isNotEmpty
                                                      ? _mController
                                                          .onChainPositionList
                                                          .length
                                                      : 1))),
                                  // 底部让出80导航栏高度，避免滑到底部展示不全
                                  const SliverToBoxAdapter(
                                      child: SizedBox(height: 80)),
                                ]),
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 法币切换弹框
  void showCurrencyChose() {
    showJCModalBottomSheet(context, context.l10n().change_coin_perform_setting,
        const MSXWalletSelectFiatCurrency(), 620);
  }

  Widget _itemAssetBuilder(BuildContext context, int index, bool isShowAsset) {
    if (_mController.onChainAssetList.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        top: 60,
        bottom: 40,
        drawablePadding: 10,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      );
    }
    MSXWalletOnchainListModel bean =
        _mController.onChainAssetList[index];
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro,
          vertical: MSXUIConstants.px_12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: MSXUIConstants.px_28,
            width: MSXUIConstants.px_28,
            decoration: BoxDecoration(
              color: context.cvColors().fillThirdColor,
              borderRadius: const BorderRadius.all(Radius.circular(100)),
            ),
            child: SizedBox(
              width: MSXUIConstants.px_28,
              height: MSXUIConstants.px_29,
              child: Container(
                alignment: Alignment.bottomCenter,
                child: ClipOval(
                  child: Image.network(
                    bean.imageUrl ?? '',
                    width: MSXUIConstants.px_28,
                    height: MSXUIConstants.px_28,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(
            width: MSXUIConstants.px_12,
          ),
          Text(
            bean.symbol ?? '',
            style: context.cvColors().textFirst.s16W500,
          ),
          const Spacer(),
          Text(
            _mController.blanceModel.value.isShowAsset.value == true
                ? bean.balance?.onChainQuantityFormat(showK: false) ?? '--'
                : getHideAssetText(),
            style: context.cvColors().textFirst.s16W500,
          ),
        ],
      ),
    );
  }

  /// 跳转到k线页面
  void jumpToChainKline(XCMAssetPositionListModel position) {
    if (position.isDeleted == true) {
      MSXOnChainRiskNoticeManager.showDeletedtoastContent(context: context);
      return;
    }
    context.push(
      MSXRouterManifest.onChainKLineMainPage(
        symbol: position.symbol ?? '',
        chain: position.chainName?.toLowerCase() ?? '',
        address: position.address ?? '',
      ),
    );
  }

  Widget _itemPositionBuilder(
      BuildContext context, int index, bool isShowAsset) {
    if (_mController.onChainPositionList.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        top: 60,
        bottom: 40,
        drawablePadding: 10,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      );
    }
    XCMAssetPositionListModel position =
        _mController.onChainPositionList[index];
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => jumpToChainKline(position),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro,
          vertical: MSXUIConstants.px_12,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MSXOnChainSymbolAvatarWidget(
                  name: position.symbol ?? '',
                  chainName: position.chainName ?? '',
                  symbolImage: position.imageUrl,
                  chainImage: position.chainIconUrl,
                  width: MSXUIConstants.px_28,
                  height: MSXUIConstants.px_28,
                  chainWidth: 12,
                  chainHeight: 12,
                ),
                const SizedBox(width: MSXUIConstants.px_12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      position.symbol ?? '',
                      style: context.cvColors().textFirst.s16W500,
                    ),
                    const SizedBox(height: MSXUIConstants.px_2),
                    Text(position.name ?? '',
                        style: context.cvColors().textThird.s12W400),
                  ],
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _mController.blanceModel.value.isShowAsset.value == true
                            ? position.getAmount
                            : getHideAssetText(),
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      const SizedBox(height: 4),
                      Text(
                          _mController.blanceModel.value.isShowAsset.value ==
                                  true
                              ? position.getValueInUsd
                              : getHideAssetText(),
                          style: context.cvColors().textThird.s12W400),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: MSXUIConstants.px_12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildLabelContent(
                    context.l10n().on_chain_kline_asset_cost_price,
                    position.getCostPrice,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildLabelContent(
                    context.l10n().on_chain_kline_latest_price,
                    position.getCurrentPrice,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildLabelContent(
                    '${context.l10n().on_chain_kline_profit}(USDT)',
                    position.getProfitLoss,
                    crossAxisAlignment: CrossAxisAlignment.end,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabelContent(
    String label,
    String content, {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start,
  }) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          label,
          style: context.cvColors().textThird.s12W400,
        ),
        Text(
          _mController.blanceModel.value.isShowAsset.value == true
              ? content
              : getHideAssetText(),
          style: context.cvColors().textFirst.s14W400,
        ),
      ],
    );
  }
}
