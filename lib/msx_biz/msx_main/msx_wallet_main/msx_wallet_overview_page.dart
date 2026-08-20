import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_overview_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_recharge_hint_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_rate_app_store_manager.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_balance_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_balance_analysis.dart';
import 'package:msx/msx_biz/msx_main/msx_interfaces/msx_refresh_interface.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

/// 资产->总览
class MSXWalletOverviewPage extends ConsumerStatefulWidget {
  final MSXJCTabControl tabControl;

  const MSXWalletOverviewPage({Key? key, required this.tabControl})
      : super(key: key);

  @override
  ConsumerState<MSXWalletOverviewPage> createState() =>
      MSXWalletOverviewPageState();
}

class MSXWalletOverviewPageState extends ConsumerState<MSXWalletOverviewPage> with MSXRefreshListener {
  final _mController = Get.find<MSXWalletOverviewController>();
  MSXHomeBalanceCardController? controller;
  late RefreshController refreshController;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    super.initState();

    // 记录初始可见时间
    _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
    
    refreshController= RefreshController(initialRefresh: false);
    try {
      if (Get.isRegistered<MSXHomeBalanceCardController>()) {
        controller = Get.find<MSXHomeBalanceCardController>();
      } } catch (e) {
    }
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin) {
        setState(() {
          _mController.setWaitingLoad(true);
          // 清理数据
          _mController.clearOverviewData();
        });
      } else {
        setState(() {
          // 登录时刷新数据
          _mController.getCoinConvertRateList();
        });
      }
    });

    // 监听 _mController.jubitWalletBalanceModel ，如果盈利，就触发appstore评分对话框
    bool hasShownDialog = false;
    MSXRateAppStoreManager().init(context);
    _mController.jubitWalletBalanceModel.value.profitStats.listen((model) {
      final todayPnl = model.todayPnlRate?.reverseFormat() ?? 0.0;
      if (todayPnl > 0.05 && !hasShownDialog) {
        MSXRateAppStoreManager().showRateDialog(context);
        hasShownDialog = true;
      }
    });
  }

  @override
  void dispose() {
    // 页面销毁时上报停留时长
    _trackStayTime();
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Overview',
      );
      _visibleTimestamp = null;
    }
  }

  // 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXWalletMainTracker.trackWalletLoadTime(
        subTab: 'Overview',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  void _lifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.active:
        _mController.onRefresh();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    _mController.setContext(context);
    _mController.setRefreshListener(this);
    _mController.isDark.value = MSXAppInfoManager().appInfo?.themeMode == "dark";
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.jubitWalletBalanceModel.value.coinCovert.value) {
      if (_mController.jubitWalletBalanceModel.value.coinCovert.isNotEmpty) {
        _mController.jubitWalletBalanceModel.value.coinCovert.value = next;
        _mController.getCoinConvertRateList();
      } else {
        _mController.jubitWalletBalanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext !=
        _mController.jubitWalletBalanceModel.value.fiatConvert.value) {
      if (_mController
          .jubitWalletBalanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.jubitWalletBalanceModel.value.fiatConvert.value = fiatNext;
        _mController.getCoinConvertRateList();
      } else {
        _mController.jubitWalletBalanceModel.value.fiatConvert.value = fiatNext;
      }
    }

    return ChildPageLifecycleWrapper(
      index: 0,
      wantKeepAlive: true,
      onLifecycleEvent: _lifecycleEvent,
      child: Obx(() {
        final overViewModel = _mController.overViewModel.value;
        if((overViewModel.totalUsdtAmount?.toDouble()?? 0.0) > 0.0){
          _trackLoadTime();
        }
        return _getOverviewContent();
      }),
    );
  }

  ///管理总览样式
  Widget _getOverviewContent() {
    if ((MSXAssetsCommon.totalUsdtAmount.toDouble()>0) ||((_mController.overViewModel.value.totalUsdtAmount?.toDouble()??0.0)>0)) {
      return _overviewWidget();
    } else {
      return MSXWalletRechargeHintPage();
    }
  }

  Widget _overviewWidget() {
    return Container(
        child: SmartRefresher(
            enablePullUp: false,
            enablePullDown: true,
            onRefresh: _mController.onRefresh,
            controller: refreshController,
            child: SingleChildScrollView(
              child: [
                ///头部展示
                MSXWalletHeadWidget(
                  type: WALLET_OVERVIEW,
                  jubitWalletBalanceModel:
                      _mController.jubitWalletBalanceModel.value,
                  overViewCall: () {
                    _mController.changeKCartType(1);
                  },
                  changeAssetStatus: () {
                    _mController.changeAssetStatus(!_mController
                        .jubitWalletBalanceModel.value.isShowAsset.value);
                  },
                  isWaitingLoad: _mController.isWaitingLoad.value,
                ),
                if (_mController
                        .jubitWalletBalanceModel.value.kCartType.value ==
                    1)
                  Column(
                    children: [
                      MSXBalanceChartView(
                        controllerTag: 'assets_overview_chart',
                        initDataType: _mController.balanceChartInitType.value,
                        initTrendItems: _mController.initTrendItems,
                        isShowAsset: _mController.jubitWalletBalanceModel.value.isShowAsset.value,
                        changedDataTypeCallBack: (dataType, trendItems) {
                          _mController.balanceChartInitType.value = dataType;
                          _mController.initTrendItems?.value = trendItems
                              ?.map((e) => MSXAssetTrendItem(
                            period: e.period,
                            valuationUsdt: e.valuationUsdt,
                          ))
                              .toList() ??
                              [];
                        },
                      ) ,
                      InkWell(
                        onTap: () {
                          _mController.changeKCartType(0);
                        },
                        child: Container(
                          height: MSXUIConstants.px_40,
                          alignment: Alignment.center,
                          child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxWalletsWalletArrowUp,
                                  noDark: true),
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcATop)),
                        ),
                      ),
                    ],
                  ),
                MSXWalletFunctionsWidget(type: WALLET_OVERVIEW),
                MSXCommonDividerLine(),
                Text(
                  context.l10n().wallet_asset_distribution_f,
                  style: context.cvColors().textFirst.s16W600,
                ).intoPadding(
                    padding: EdgeInsets.only(
                        top: MSXUIConstants.px_14,
                        bottom: MSXUIConstants.px_14,
                        left: MSXUIConstants.commonPageMarginPro,
                        right: MSXUIConstants.commonPageMarginPro)),
                if (_mController.spotShow.value) _buildSpotAccount(),
                if (_mController.uFutureShow.value) _builduFutureAccount(),
                if (_mController.financeShow.value)
                  _buildFinanceAccount(context),
                if (_mController.onChainShow.value) _buildOnChainAccount(),
                if (_mController.onJuPayShow.value) _buildJuCardAccount(),
                const SizedBox(
                  height: MSXUIConstants.px_12,
                ),
                // Padding(
                //   padding: const EdgeInsets.symmetric(
                //       horizontal: MSXUIConstants.commonPageMarginPro),
                //   child: MSXSafeDepositWidget(),
                // ),
                // 底部让出80导航栏高度，避免滑到底部展示不全
                const SizedBox(height: 80),
              ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
            )));
  }

  Padding _buildFinanceAccount(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
        child: InkWell(
          onTap: () {
            setState(() {
              widget.tabControl.animateTo(
                MSXWalletTabHelper.walletTypeToIndex(WALLET_FINANCIA));
            });
          },
          child: Row(children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsWalletAccountEarn,noDark: true),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(
              width: MSXUIConstants.px_8,
            ),
            Text(
              context.l10n().wallet_financial_account_f,
              style: context.cvColors().textFirst.s16W400,
            ),
            Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: MSXUIConstants.px_1),
              child: Text(
                _mController.jubitWalletBalanceModel.value.isShowAsset == true
                    ? '${_mController.financeAmount.value} ${ _mController.jubitWalletBalanceModel.value.coinCovert
                    .toUpperCase()}'
                    : getHideAssetText(),
                style: context.cvColors().textSecond.s14W400,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: MSXUIConstants.px_8,top: MSXUIConstants.px_1),
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn)),
            )
          ]),
        ));
  }

  /// 现货账户
  Widget _buildSpotAccount() {
    return Padding(
      padding: EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
      child: InkWell(
        onTap: () {
          setState(() {
            widget.tabControl.animateTo(
                MSXWalletTabHelper.walletTypeToIndex(WALLET_SPOT));
          });
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsWalletAccountSpot,noDark: true),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(
              width: MSXUIConstants.px_8,
            ),
            Text(
              context.l10n().wallet_spot_account_f,
              style: context.cvColors().textFirst.s16W400,
            ),
            Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 1.0),
              child: Text(
                _mController.jubitWalletBalanceModel.value.isShowAsset == true
                    ? '${_mController.spotAmount.value} ${_mController.jubitWalletBalanceModel.value.coinCovert
                    .toUpperCase()}'
                    : getHideAssetText(),
                style: context.cvColors().textSecond.s14W400,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: MSXUIConstants.px_8,top: MSXUIConstants.px_1),
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildOnChainAccount() {
    return Padding(
      padding: EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
      child: InkWell(
        onTap: () {
          setState(() {
            widget.tabControl.animateTo(
                MSXWalletTabHelper.walletTypeToIndex(WALLET_ONCHAIN));
          });
        },
        child: Row(
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsWalletAccountOnchain,noDark: true),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(
              width: MSXUIConstants.px_8,
            ),
            Text(
              context.l10n().wallet_b_chain_account_f,
              style: context.cvColors().textFirst.s16W400,
            ),
            Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: MSXUIConstants.px_1),
              child: Text(
                _mController.jubitWalletBalanceModel.value.isShowAsset == true
                    ? '${_mController.onChainAmount.value} ${  _mController.jubitWalletBalanceModel.value.coinCovert
                    .toUpperCase()}'
                    : getHideAssetText(),
                style: context.cvColors().textSecond.s14W400,
                strutStyle: StrutStyle(forceStrutHeight: true),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: MSXUIConstants.px_8,top: MSXUIConstants.px_1),
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn)),
            )
          ],
        ),
      ),
    );
  }

  /// 合约账户
  Widget _builduFutureAccount() {
    return Padding(
      padding: EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
      child: InkWell(
        onTap: () {
          setState(() {
            eventBus.fire(
                MSXFinanceContractSelectEvent(
                    tabName: MSXWalletContractType.FUTURES_U.value),
                sticky: true);
            widget.tabControl.animateTo(
                MSXWalletTabHelper.walletTypeToIndex(WALLET_CONTRACT));
          });
        },
        child: Row(
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsWalletAccountFutures,noDark: true),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(
              width: MSXUIConstants.px_8,
            ),
            Text(
              context.l10n().wallet_u_contract_account_f,
              style: context.cvColors().textFirst.s16W400,
            ),
            Spacer(),
            ..._buildIsOpenContract()
          ],
        ),
      ),
    );
  }

  /// 是否开通了合约
  List<Widget> _buildIsOpenContract() {
    List<Widget> childrensWidget = [];
    if (!_mController.ifOpenContract.value) {
      childrensWidget.add(Padding(
        padding: const EdgeInsets.only(bottom: MSXUIConstants.px_1),
        child: Text(context.l10n().flutter_wallet_not_open,
            style: context.cvColors().textSecond.s14W400),
      ));
    } else {
      childrensWidget.addAll([
        Padding(
          padding: const EdgeInsets.only(bottom: MSXUIConstants.px_1),
          child: Text(
            _mController.jubitWalletBalanceModel.value.isShowAsset.value
                ?'${_mController.uFutureAmount.value} ${_mController.jubitWalletBalanceModel.value.coinCovert.toUpperCase()}'
                : getHideAssetText(),
            style: context.cvColors().textSecond.s14W400,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: MSXUIConstants.px_8,top: MSXUIConstants.px_1),
          child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight, noDark: true),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcIn)),
        )
      ]);
    }

    return childrensWidget;
  }

  /// JuCard
  Widget _buildJuCardAccount() {
    return Padding(
      padding: EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
      child: InkWell(
        onTap: () {
          setState(() {
            widget.tabControl.animateTo(
                MSXWalletTabHelper.walletTypeToIndex(WALLET_FOUNDS));
          });
        },
        child: Row(
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsWalletAccountFunds,noDark: true),
              width: MSXUIConstants.px_20,
              height: MSXUIConstants.px_20,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(
              width: MSXUIConstants.px_8,
            ),
            Text(
              context.l10n().wallet_b_jupay_account_f,
              style: context.cvColors().textFirst.s16W400,
            ),
            // Stack(
            //   children: [
            //     InkWell(
            //       onTap: () {
            //         showCommonTipsBottomSheetDialog(context,
            //             title: context.l10n().hint,
            //             content: context.l10n().fund_account_hint);
            //       },
            //       child: Text(
            //         context.l10n().wallet_b_jupay_account_f,
            //         style: context.cvColors().textFirst.s16W400,
            //       ),
            //     ),
            //     Positioned(
            //       left: 0,
            //       right: 0,
            //       bottom: -1,
            //       child: CustomPaint(
            //         painter: MSXDashedUnderlinePainter(
            //           color: context.cvColors().textFirst,
            //           strokeWidth: 2,
            //           dashWidth: 3,
            //           dashSpace: 2,
            //         ),
            //         size: const Size(double.infinity, 1),
            //       ),
            //     )
            //   ],
            // ),
            Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: MSXUIConstants.px_1),
              child: Text(
                _mController.jubitWalletBalanceModel.value.isShowAsset == true
                    ? '${_mController.juPayAmount.value} ${_mController.jubitWalletBalanceModel.value.coinCovert.toUpperCase()}'
                    : getHideAssetText(),
                style: context.cvColors().textSecond.s14W400,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: MSXUIConstants.px_8,top: MSXUIConstants.px_1),
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn)),
            )
          ],
        ),
      ),
    );
  }

  @override
  void refreshEnded(bool success) {
    if(success) {
      refreshController.refreshCompleted();
    }else{
      refreshController.refreshFailed();
    }
  }

}
