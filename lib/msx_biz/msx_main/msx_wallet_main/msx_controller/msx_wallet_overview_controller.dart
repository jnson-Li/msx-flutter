import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_modal.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_profit_loss_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_analysis_profit_loss/msx_utils/msx_analysis_data_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_BaseGetxController.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'dart:async';

import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_balance_analysis.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_interfaces/msx_refresh_interface.dart';

class MSXWalletOverviewController extends MSXBaseGetxController {
  late BuildContext context;

  /// 等待加载数据
  RxBool isWaitingLoad = true.obs;

  //是不是子账户
  RxBool isSubAccount = false.obs;

  //是否是0资产
  RxBool noAsset = false.obs;

  //是否开通合约
  RxBool ifOpenContract = false.obs;

  //资金数据
  Rx<MSXWalletOverViewModel> overViewModel = MSXWalletOverViewModel().obs;

  //是否显示0资产账户
  RxBool isShowZeroAsset = true.obs;

  //当前主题色
  RxBool isDark = false.obs;

  ///头部model
  Rx<MSXWalletBalanceModel> msxWalletBalanceModel = MSXWalletBalanceModel().obs;

  ///折线图
  Rx<MSXBalanceChartDataType> balanceChartInitType =
      MSXBalanceChartDataType.oneDay.obs;
  RxList<MSXAssetTrendItem>? initTrendItems = <MSXAssetTrendItem>[].obs;

  //总览数据
  RxString uFutureAmount = "0.00".obs;
  RxString bFutureAmount = "0.00".obs;
  RxString spotAmount = "0.00".obs;
  RxString marginAmount = "0.00".obs;
  RxString onChainAmount = "0.00".obs;

  /// 资金账户总览行。失败为 null，页面显示 --，不并入头部总资产。
  final Rx<MSXNewFundingBalanceKind> fundBalanceKind =
      MSXNewFundingBalanceKind.cleared.obs;
  final RxnString fundUsdtAmount = RxnString();
  final RxnString fundBtcAmount = RxnString();

  /// RWA 现货总览行。失败为 null，页面显示 --，不并入头部总资产。
  final Rx<MSXNewFundingBalanceKind> rwaSpotBalanceKind =
      MSXNewFundingBalanceKind.cleared.obs;
  final RxnString rwaSpotUsdtAmount = RxnString();
  final RxnString rwaSpotBtcAmount = RxnString();

  /// RWA 合约总览行，取 balance/total 的 FUTURES_RWA_U。缺字段按 0，请求失败按 --。
  final Rx<MSXNewFundingBalanceKind> rwaContractBalanceKind =
      MSXNewFundingBalanceKind.cleared.obs;
  final RxnString rwaContractUsdtAmount = RxnString();
  final RxnString rwaContractBtcAmount = RxnString();

  /// RWA 合约是否已开通。null 表示未登录、查询中或查询失败，按金额展示；false 时总览行显示「未开通」。
  final RxnBool rwaContractOpened = RxnBool();

  /// Pre-IPO 总览行。用估值接口的折 U / 折 BTC，失败显示 --，不并入头部总资产。
  final Rx<MSXNewFundingBalanceKind> preIpoBalanceKind =
      MSXNewFundingBalanceKind.cleared.obs;
  final RxnString preIpoUsdtAmount = RxnString();
  final RxnString preIpoBtcAmount = RxnString();

  int _extraBalanceRequestId = 0;

  RxBool spotShow = true.obs;

  ///合约账户
  RxBool uFutureShow = true.obs;
  RxBool onChainShow = false.obs;

  final repository = MSXWalletRepository().obs;
  MSXRefreshListener? refreshListener;
  final profitLossRepository =
      MSXWalletsProfitLossRepository(MSXAnalysisAccountType.all);

  /// 测试可替换盈亏 analysis 请求，生产路径继续走 [profitLossRepository]。
  @visibleForTesting
  Future<MSXProfitLossAnalysisModel?> Function(String? type)?
      debugAnalysisFetcher;

  // 事件订阅
  StreamSubscription? _loginStatusSubscription;

  void setContext(BuildContext ctx) {
    context = ctx;
  }

  void setRefreshListener(MSXRefreshListener listener) {
    refreshListener = listener;
  }

  void setWaitingLoad(bool isWaitingLoad) {
    this.isWaitingLoad.value = isWaitingLoad;
    update();
  }

  @override
  void onInit() {
    super.onInit();
    _configData();
    // 监听登录状态变化
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      _handleLoginStatusChange(event.isLogin);
    });

    if (MSXUserInfoManager().isLogin()) {
      getProfitLossStats();
      gettingStatus();
    } else {
      // 如果未登录，清理数据
      clearOverviewData();
    }
  }

  void _configData() {
    uFutureShow.value =
        Global.channelConfigModel?.appConfig?.hideFutures == false;
    onChainShow.value =
        Global.channelConfigModel?.appConfig?.hideOnChain == false;
  }

  /// 处理登录状态变化
  void _handleLoginStatusChange(bool isLoggedIn) {
    if (isLoggedIn) {
      // 登录时刷新数据
      getProfitLossStats();
      gettingStatus();
    } else {
      // 登出时清理数据
      clearOverviewData();
    }
  }

  void changeKCartType(int index) {
    msxWalletBalanceModel.value.kCartType.value = index;
    update();
  }

  /// 刷新
  void onRefresh() {
    getCoinConvertRateList();
  }

  /// 法币切换弹框
  void showCurrencyChose() {
    showJCModalBottomSheet(context, context.l10n().change_coin_perform_setting,
        const MSXWalletSelectFiatCurrency(), 620);
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        msxWalletBalanceModel.value.isShowAsset.value = true;
        changeAssetStatus(msxWalletBalanceModel.value.isShowAsset.value);
        update();
      } else {
        msxWalletBalanceModel.value.isShowAsset.value = value;
        update();
      }
    });
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    gettingStatus();
  }

  //获取折合汇率列表
  void getCoinConvertRateList() async {
    msxWalletBalanceModel.value.isShowAsset.value =
        (await MSXWalletPrefs.getAssetIsEyes())!;
    _getContractState();
    _getData();
    // 盈亏数据
    getProfitLossStats();
    refreshListener?.onRefreshEnded(true);
  }

  //是否开通合约
  Future<void> _getContractState() async {
    final status = await _queryContractOpenStatus();
    // 查询失败或 open 字段异常时状态未知：保留上一次结论，不把未知当成已开通或未开通。
    if (status != null) {
      ifOpenContract.value = status;
    }
    update();
  }

  /// 币币合约开通状态：true 已开通，false 未开通，null 未知。
  /// 只认响应里的 open 字段；rwaOpen 属于 RWA 合约，不能用来判断币币合约。
  Future<bool?> _queryContractOpenStatus() async {
    try {
      final infoBean = await futuresRepository.getContractState(
        futuresTypeApi: "future-u",
        // 未开通可能直接返回 contract_not_open，由总览行的「未开通」承接，不弹全局 toast。
        apiErrorHandler: _isContractNotOpenError,
      );
      return MSXContractAccountInfo.openStatusOf(infoBean);
    } catch (error, stackTrace) {
      if (error is MSXJCBizError && _isContractNotOpenError(error)) {
        return false;
      }
      debugPrint(
        'MSXWalletOverviewController contract open state failed: ${error.runtimeType}\n$stackTrace',
      );
      return null;
    }
  }

  static bool _isContractNotOpenError(MSXJCBizError error) {
    return error.code == 'contract_not_open' ||
        error.message == 'contract_not_open' ||
        error.mc == 'contract_not_open';
  }

  /// 币币合约开通状态仓库，测试可替换。
  MSXFuturesPublicRepository futuresRepository = MSXFuturesPublicRepository();

  /// 测试用：只执行币币合约开通状态查询，不触发资金等其他请求。
  @visibleForTesting
  Future<void> debugLoadContractState() => _getContractState();

  /// 测试用：只触发资金、RWA 现货、RWA 合约开通状态和 Pre-IPO 四行请求，不触发总览与盈亏请求。
  @visibleForTesting
  void debugLoadExtraBalances() => _loadExtraAccountBalances();

  //资金数据
  void _getData() async {
    final fiat = (context as WidgetRef).read(fiatConvertProvider);
    _loadExtraAccountBalances();

    MSXSentryHomePerformance.observePageData(
        'assets_overview',
        () => repository.value.getOverviewData(convert: fiat).then((value) {
              //设置资金数据。RWA 合约行只读 FUTURES_RWA_U，不再加进头部总额。
              if (value != null) {
                overViewModel.value = value;
                _settingData();
                _applyRwaContractOverview(value);
              } else {
                _markRwaContractOverviewFailed();
              }
              update();
            }).onError((error, stackTrace) {
              _markRwaContractOverviewFailed();
              refreshListener?.onRefreshEnded(false);
              update();
            }),
        pages: {'/main/assets'});
  }

  /// 获取盈亏数据
  void getProfitLossStats() {
    String type;
    if (balanceChartInitType.value == MSXBalanceChartDataType.oneDay) {
      type = '1';
    } else if (balanceChartInitType.value == MSXBalanceChartDataType.sevenDay) {
      type = '2';
    } else {
      type = '3';
    }
    // 初始化时设置为加载状态
    isWaitingLoad.value = true;
    MSXSentryHomePerformance.observePageData(
        'assets_analysis',
        () => (debugAnalysisFetcher?.call(type) ??
                    profitLossRepository.analysis(type))
                .then((value) {
              isWaitingLoad.value = false;
              if (value != null) {
                msxWalletBalanceModel.value.profitStats.value = value;
                String amount;
                // 只刷新趋势点，保留用户当前选择的 1/7/30 日周期，避免下拉或切 Tab 后被打回 1 日。
                initTrendItems?.value = value.trendList
                        ?.map((e) => MSXAssetTrendItem(
                              period: e.period?.toInt() ?? 0,
                              valuationUsdt: e.valuationUsdt ?? '',
                            ))
                        .toList() ??
                    [];
                if (msxWalletBalanceModel.value.coinCovert.toLowerCase() ==
                    "btc") {
                  msxWalletBalanceModel.value.totalAssetsAmount.value =
                      value.totalBalanceBtc?.toTotalAssetDecimalString() ??
                          getBtcZeroAssetText();
                  amount = getProfitLossString(
                      value.todayPnlBtc?.toTotalAssetDecimalString() ??
                          getBtcZeroAssetText(),
                      value.todayPnlRate);
                } else {
                  msxWalletBalanceModel.value.totalAssetsAmount.value =
                      value.totalBalanceUsdt?.toTotalAssetDecimalString() ??
                          getUSDTZeroAssetText();
                  amount = getProfitLossString(
                      value.todayPnl?.toTotalAssetDecimalString() ??
                          getUSDTZeroAssetText(),
                      value.todayPnlRate);
                }
                msxWalletBalanceModel.value.todayProfitLossAmount.value =
                    amount;
              }
              update();
            }).onError((error, stackTrace) {
              isWaitingLoad.value = false;
              update();
            }),
        pages: {'/main/assets'});
  }

  //设置数据
  Future<void> _settingData() async {
    String convertAmount = "0.00";

    convertAmount = repository.value.calculatePricingCurrency(
            "btc", overViewModel.value.totalBtcNetAmount ?? '0') ??
        "0.00";

    msxWalletBalanceModel.value.totalAssetsConvertAmount.value = convertAmount;
    update();

    if (overViewModel.value.totalBtcNetAmount == null ||
        overViewModel.value.totalBtcNetAmount?.toDoubleOrNull() == 0) {
      noAsset.value = true;
    } else {
      noAsset.value = false;
    }
    if (msxWalletBalanceModel.value.coinCovert.toLowerCase() == "btc") {
      // jubitWalletBalanceModel.value.totalAssetsAmount.value =
      //     overViewModel.value.totalBtcNetAmount?.toTotalAssetDecimalString() ??
      //         getBtcZeroAssetText();
      //设置资产
      spotAmount.value = overViewModel.value.assets?.spot?.netBtcAmount
              ?.toTotalAssetDecimalString() ??
          getBtcZeroAssetText();
      marginAmount.value = overViewModel.value.assets?.lever?.netBtcAmount
              ?.toTotalAssetDecimalString() ??
          getBtcZeroAssetText();
      uFutureAmount.value = overViewModel.value.assets?.futuresU?.netBtcAmount
              ?.toTotalAssetDecimalString() ??
          getBtcZeroAssetText();
      bFutureAmount.value = overViewModel.value.assets?.futuresC?.netBtcAmount
              ?.toTotalAssetDecimalString() ??
          getBtcZeroAssetText();

      onChainAmount.value = overViewModel.value.assets?.cedefi?.netBtcAmount
              ?.toTotalAssetDecimalString() ??
          getBtcZeroAssetText();
    } else {
      // jubitWalletBalanceModel.value.totalAssetsAmount.value =
      //     overViewModel.value.totalUsdtAmount?.toTotalAssetDecimalString() ??
      //         getUSDTZeroAssetText();
      //设置资产
      spotAmount.value = overViewModel.value.assets?.spot?.totalUsdtAmount
              ?.toTotalAssetDecimalString() ??
          getUSDTZeroAssetText();
      marginAmount.value = overViewModel.value.assets?.lever?.totalUsdtAmount
              ?.toTotalAssetDecimalString() ??
          getUSDTZeroAssetText();
      uFutureAmount.value = overViewModel
              .value.assets?.futuresU?.totalUsdtAmount
              ?.toTotalAssetDecimalString() ??
          getUSDTZeroAssetText();
      bFutureAmount.value = overViewModel
              .value.assets?.futuresC?.totalUsdtAmount
              ?.toTotalAssetDecimalString() ??
          getUSDTZeroAssetText();
      onChainAmount.value = overViewModel.value.assets?.cedefi?.totalUsdtAmount
              ?.toTotalAssetDecimalString() ??
          getUSDTZeroAssetText();
    }
  }

  /// 清理概览数据（用户登出时调用）
  void clearOverviewData() {
    try {
      // 重置所有概览相关数据
      overViewModel.value = MSXWalletOverViewModel();
      msxWalletBalanceModel.value = MSXWalletBalanceModel();

      // 重置各账户金额
      uFutureAmount.value = "0.00";
      bFutureAmount.value = "0.00";
      spotAmount.value = "0.00";
      marginAmount.value = "0.00";
      onChainAmount.value = "0.00";
      _clearExtraBalances();
      _clearRwaContractOverview();

      // 重置状态
      isWaitingLoad.value = true;
      noAsset.value = false;
      ifOpenContract.value = false;
      isSubAccount.value = false;

      // 重置显示状态
      spotShow.value = true;
      _configData();
      isShowZeroAsset.value = true;

      // 清理图表数据
      initTrendItems?.value = [];
      balanceChartInitType.value = MSXBalanceChartDataType.oneDay;

      update();
    } catch (e) {}
  }

  /// 总览的资金账户、RWA 现货、RWA 合约开通状态和 Pre-IPO 行。分开请求，一边失败不把另一边改成失败。
  void _loadExtraAccountBalances() {
    if (!MSXUserInfoManager().isLogin()) {
      _clearExtraBalances();
      return;
    }
    final requestId = ++_extraBalanceRequestId;
    _loadFundOverviewRow(requestId);
    _loadRwaSpotOverviewRow(requestId);
    _loadRwaContractOpenState(requestId);
    _loadPreIpoOverviewRow(requestId);
  }

  /// RWA 合约开通状态，和币币合约行一样未开通时显示「未开通」。查询失败置 null，不把失败显示成未开通。
  Future<void> _loadRwaContractOpenState(int requestId) async {
    return await MSXSentryHomePerformance.observePageData(
        'RwaContractOpenState',
        () => _sentryLoadRwaContractOpenState(requestId),
        pages: {'/main/assets'});
  }

  Future<void> _sentryLoadRwaContractOpenState(int requestId) async {
    try {
      final account = await repository.value.getRwaContractAccountInfo();
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      rwaContractOpened.value =
          MSXRwaContractBalanceDisplay.isAccountOpened(account);
    } catch (error, stackTrace) {
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      rwaContractOpened.value = null;
      debugPrint(
        'MSXWalletOverviewController rwa contract open state failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  Future<void> _loadFundOverviewRow(int requestId) async {
    return await MSXSentryHomePerformance.observePageData(
        'FundOverviewRow', () => _sentryLoadFundOverviewRow(requestId),
        pages: {'/main/assets'});
  }

  Future<void> _sentryLoadFundOverviewRow(int requestId) async {
    try {
      final balances = await repository.value.getFundAccountBalances();
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      if (balances == null) {
        _markFundOverviewFailed();
        return;
      }
      fundUsdtAmount.value = balances.totalUsdtAmount;
      fundBtcAmount.value = balances.totalBtcAmount;
      fundBalanceKind.value = MSXNewFundingBalanceKind.success;
    } catch (error, stackTrace) {
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      _markFundOverviewFailed();
      debugPrint(
        'MSXWalletOverviewController fund row failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  Future<void> _loadRwaSpotOverviewRow(int requestId) async {
    return await MSXSentryHomePerformance.observePageData(
        'RwaSpotOverviewRow', () => _sentryLoadRwaSpotOverviewRow(requestId),
        pages: {'/main/assets'});
  }

  Future<void> _sentryLoadRwaSpotOverviewRow(int requestId) async {
    try {
      final balances = await repository.value.getRwaSpotBalances();
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      if (balances == null) {
        _markRwaSpotOverviewFailed();
        return;
      }
      rwaSpotUsdtAmount.value = balances.totalUsdtAmount;
      rwaSpotBtcAmount.value = balances.totalBtcAmount;
      rwaSpotBalanceKind.value = MSXNewFundingBalanceKind.success;
    } catch (error, stackTrace) {
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      _markRwaSpotOverviewFailed();
      debugPrint(
        'MSXWalletOverviewController rwa spot row failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  bool _extraBalanceStillCurrent(int requestId) {
    if (requestId != _extraBalanceRequestId) {
      return false;
    }
    if (!MSXUserInfoManager().isLogin()) {
      _clearExtraBalances();
      return false;
    }
    return true;
  }

  void _clearExtraBalances() {
    _extraBalanceRequestId++;
    fundUsdtAmount.value = null;
    fundBtcAmount.value = null;
    fundBalanceKind.value = MSXNewFundingBalanceKind.cleared;
    rwaSpotUsdtAmount.value = null;
    rwaSpotBtcAmount.value = null;
    rwaSpotBalanceKind.value = MSXNewFundingBalanceKind.cleared;
    rwaContractOpened.value = null;
    _clearPreIpoOverview();
  }

  /// Pre-IPO 总览只用估值接口。解析失败显示 --，不用持仓列表加总，也不改头部总资产。
  Future<void> _loadPreIpoOverviewRow(int requestId) async {
    return await MSXSentryHomePerformance.observePageData(
        'PreIpoOverviewRow', () => _sentryLoadPreIpoOverviewRow(requestId),
        pages: {'/main/assets'});
  }

  Future<void> _sentryLoadPreIpoOverviewRow(int requestId) async {
    try {
      final valuation = await repository.value.getPreIpoValuation();
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      if (valuation == null) {
        _markPreIpoOverviewFailed();
        return;
      }
      preIpoUsdtAmount.value = valuation.totalUsdtAmount;
      preIpoBtcAmount.value = valuation.totalBtcAmount;
      preIpoBalanceKind.value = MSXNewFundingBalanceKind.success;
    } catch (error, stackTrace) {
      if (!_extraBalanceStillCurrent(requestId)) {
        return;
      }
      _markPreIpoOverviewFailed();
      debugPrint(
        'MSXWalletOverviewController pre-ipo row failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  void _clearPreIpoOverview() {
    preIpoUsdtAmount.value = null;
    preIpoBtcAmount.value = null;
    preIpoBalanceKind.value = MSXNewFundingBalanceKind.cleared;
  }

  void _markPreIpoOverviewFailed() {
    preIpoUsdtAmount.value = null;
    preIpoBtcAmount.value = null;
    preIpoBalanceKind.value = MSXNewFundingBalanceKind.failed;
  }

  void _markFundOverviewFailed() {
    fundUsdtAmount.value = null;
    fundBtcAmount.value = null;
    fundBalanceKind.value = MSXNewFundingBalanceKind.failed;
  }

  /// 字段缺失按 0。金额无法解析也按 0，避免总览成功时把这一行显示成失败。
  void _applyRwaContractOverview(MSXWalletOverViewModel model) {
    if (!MSXUserInfoManager().isLogin()) {
      _clearRwaContractOverview();
      return;
    }
    final asset = model.assets?.futuresRwaU;
    rwaContractUsdtAmount.value = asset?.totalUsdtAmount ?? '0';
    rwaContractBtcAmount.value = asset?.totalBtcAmount ?? '0';
    rwaContractBalanceKind.value = MSXNewFundingBalanceKind.success;
  }

  void _clearRwaContractOverview() {
    rwaContractUsdtAmount.value = null;
    rwaContractBtcAmount.value = null;
    rwaContractBalanceKind.value = MSXNewFundingBalanceKind.cleared;
  }

  void _markRwaContractOverviewFailed() {
    rwaContractUsdtAmount.value = null;
    rwaContractBtcAmount.value = null;
    rwaContractBalanceKind.value = MSXNewFundingBalanceKind.failed;
  }

  void _markRwaSpotOverviewFailed() {
    rwaSpotUsdtAmount.value = null;
    rwaSpotBtcAmount.value = null;
    rwaSpotBalanceKind.value = MSXNewFundingBalanceKind.failed;
  }

  @override
  void onClose() {
    // 取消事件订阅
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;

    super.onClose();
  }
}
