import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'dart:async';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';

import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_analysis_profit_loss/msx_utils/msx_analysis_data_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_balance_analysis.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_wallets/msx_index.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

typedef HomeBalanceAnalysisFetcher = Future<MSXProfitLossAnalysisModel?> Function({
  String quoteCurrency,
  int type,
});

/// 资产卡片控制器
class MSXHomeBalanceCardController extends GetxController {
  MSXHomeBalanceCardController({HomeBalanceAnalysisFetcher? balanceFetcher})
      : _balanceFetcher = balanceFetcher ?? MSXHomeRepository().balanceAnalysis;

  final HomeBalanceAnalysisFetcher _balanceFetcher;
  // 资产显示相关
  var isShowAsset = false.obs;
  RxString balance = '--'.obs;
  RxString balanceUnit = '--'.obs;
  RxString balancePricing = '≈ --'.obs;
  RxString pnlValue = '--'.obs;
  RxString todayPnl = '0'.obs;
  String todayPnlRate = '';
  String fiatUnit = '';
  RxBool isDisplayBalanceChart = false.obs;
  MSXBalanceChartDataType balanceChartInitType =
      MSXBalanceChartDataType.oneDay;
  List<MSXAssetTrendItem>? initTrendItems;

  // PNL标志: 0是持平 1是上涨 -1为下跌
  int pnlFlag = 0;

  // 货币转换
  String coinConvert = 'usdt';

  // 网络请求
  final repository = MSXHomeRepository();

  ///是否显示充值引导
  RxBool isShowDepositCard = false.obs;

  /// 首次资产结果确认前保持骨架；已展示的数据在同账号刷新时保留。
  final hasBalanceData = false.obs;
  final balanceFailed = false.obs;
  int? _balanceSession;
  int _balanceRequestId = 0;

  // 事件订阅
  StreamSubscription? _loginStatusSubscription;

  @override
  void onInit() {
    super.onInit();
    // 监听登录状态变化
    _loginStatusSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      _handleLoginStatusChange(event.isLogin);
    });

    if (MSXUserInfoManager().isLogin()) {
      refreshBalance();
    } else {
      // 如果未登录，清理数据
      clearBalanceData();
    }
  }

  /// 处理登录状态变化
  void _handleLoginStatusChange(bool isLoggedIn) {
    if (isLoggedIn) {
      // 登录时刷新数据
      refreshBalance();
    } else {
      // 登出时清理数据
      clearBalanceData();
    }
  }

  /// refresh balance data use request api
  Future<void> refreshBalance() async {
    _gettingStatus();
    await _loadBalanceData();
  }

  /// 加载余额数据
  Future<void> _loadBalanceData() async {
    if (MSXUserInfoManager().isLogin()) {
      await _requestBalance();
    }
  }

  /// 只允许当前账号的最新请求结束首次加载，避免账号切换时显示旧结果。
  Future<void> _requestBalance() async {
    final session = MSXUserInfoCase().sessionGeneration;
    if (_balanceSession != session) {
      clearBalanceData();
      _balanceSession = session;
    }
    final requestId = ++_balanceRequestId;
    balanceFailed.value = false;
    // 覆盖请求返回后的模型应用，再由首页观察器等待绘制帧。
    final performanceTask =
        MSXSentryHomePerformance.instance.beginData('home_balance');
    try {
      final result = await _balanceFetcher(quoteCurrency: coinConvert, type: 1);
      if (isClosed || session != MSXUserInfoCase().sessionGeneration ||
          requestId != _balanceRequestId) {
        return;
      }
      final selectedAmount = coinConvert.toLowerCase() == 'usdt'
          ? result?.totalBalanceUsdt : result?.totalBalanceBtc;
      // 缺少总资产或当前计价金额时不能认定为零资产，也不能露出 -- 布局。
      if (msxMoneyDecimal(result?.totalBalanceUsdt) == null ||
          msxMoneyDecimal(selectedAmount) == null) {
        balanceFailed.value = true;
        return;
      }
      _applyBalanceResult(result!);
      hasBalanceData.value = true;
    } catch (error) {
      performanceTask?.finish(outcome: 'error');
      if (!isClosed && session == MSXUserInfoCase().sessionGeneration &&
          requestId == _balanceRequestId) {
        balanceFailed.value = true;
      }
    } finally {
      performanceTask?.finish();
    }
  }

  void _applyBalanceResult(MSXProfitLossAnalysisModel result) {
    MSXHomeEventsTracker.trackHomeLoadTime(
      balanceLoadTime: DateTime.now().millisecondsSinceEpoch,
    );
    {
      if (result.totalBalanceBtc != null || result.totalBalanceUsdt != null) {
        _handlerBalanceToUpdateDipsplayView(result.totalBalanceUsdt ?? '');
        final tmpUnit = MSXConvertRepository().getLegalTenderUnit();
        fiatUnit = tmpUnit;
        String? eqPrice;
        if (result.totalBalanceBtc != null) {
          eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
              coin: 'btc',
              amount: result.totalBalanceBtc ?? '',
              fiat: MSXConvertRepository().currency);
        } else {
          eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
              coin: 'usdt',
              amount: result.totalBalanceUsdt ?? '',
              fiat: MSXConvertRepository().currency);
        }

        if (coinConvert.toLowerCase() == 'usdt') {
          balance.value = result.totalBalanceUsdt
                  // ?.removeGroupingSeparator()
                  ?.toTotalAssetDecimalString() ??
              '';
          balanceUnit.value = 'USDT';
        } else {
          balance.value = result.totalBalanceBtc
                  // ?.removeGroupingSeparator()
                  ?.toTotalAssetDecimalString() ??
              '';
          balanceUnit.value = 'BTC';
        }
        if (eqPrice.isNotNullOrEmpty) {
          balancePricing.value = '≈ $tmpUnit$eqPrice';
        }
      }

      String amount;
      if (coinConvert.toLowerCase() == "btc") {
        amount = getProfitLossString(
            result.todayPnlBtc?.toTotalAssetDecimalString() ??
                getBtcZeroAssetText(),
            result.todayPnlRate);
      } else {
        amount = getProfitLossString(
            result.todayPnl?.toTotalAssetDecimalString() ??
                getUSDTZeroAssetText(),
            result.todayPnlRate);
      }
      todayPnl.value = result.todayPnl ?? '0';
      pnlValue.value = amount;
      final tmp =
          double.tryParse(pnlValue.value.replaceAll(',', '').toString()) ?? 0;
      initTrendItems = result.trendList
          ?.map((e) => MSXAssetTrendItem(
                period: e.period?.toInt() ?? 0,
                valuationUsdt: e.valuationUsdt ?? '',
              ))
          .toList();
      if (initTrendItems != null) {
        balanceChartInitType = MSXBalanceChartDataType.oneDay;
      }
      update();
    }
  }

  ///old api get user balance
  Future<MSXTotalBalance?> loadTotalBalance() async {
    final value = await repository.balanceTotal();
    _handleTotalBalance(value);
    return value;
  }

  Future<void> _handleTotalBalance(MSXTotalBalance? value) async {
    if (value != null) {
      if (value.totalBtcAmount != null) {
        final tmpUnit = MSXConvertRepository().getLegalTenderUnit();
        fiatUnit = tmpUnit;
        final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: 'btc',
            amount: value.totalBtcAmount ?? '',
            fiat: MSXConvertRepository().currency);
        _handlerBalanceToUpdateDipsplayView(value.totalUsdtAmount ?? '');
        if (coinConvert.toLowerCase() == 'usdt') {
          balance.value = value.totalUsdtAmount
                  // ?.removeGroupingSeparator()
                  ?.toTotalAssetDecimalString() ??
              '';
          balanceUnit.value = 'USDT';
        } else {
          balance.value = value.totalBtcAmount
                  // ?.removeGroupingSeparator()
                  ?.toTotalAssetDecimalString() ??
              '';

          balanceUnit.value = 'BTC';
        }

        if (eqPrice.isNotNullOrEmpty) {
          balancePricing.value = '≈ $tmpUnit$eqPrice';
        }
      }
    }
  }

  /// 仅明确为零的资产显示充值引导；任何正资产都保留总资产布局。
  /// 用原始十进制值判断，避免微小余额被浮点转换误判为零。
  void _handlerBalanceToUpdateDipsplayView(String usdtTotal) {
    MSXAssetsCommon.totalUsdtAmount = usdtTotal;
    final amount = msxMoneyDecimal(usdtTotal);
    isShowDepositCard.value = amount == Decimal.zero;
    update();
  }

  void handleAddFound(BuildContext context, {String? coin}) {
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    } else {
      if (coin == null || coin.isNullOrBlank) {
        showHomeAddFoundsBottomSheet(context);
        // context.push(MSXWalletsRouters.addFounds);
      } else {
        MSXRechargeFromAccountType accountType =
            MSXRechargeFromAccountType.fromString("SPOT") ??
                MSXRechargeFromAccountType.spot;
        String path = MSXWalletsRouters.rechargeMain(coin, accountType);
        context.push(path);
      }
    }
  }

  /// 更新货币转换
  void updateCoinConvert(String newCoinConvert) {
    coinConvert = newCoinConvert;
    _loadBalanceData();
  }

  /// 切换资产显示
  void toggleAssetDisplay() {
    isShowAsset.value = !isShowAsset.value;
  }

  /// 切换余额图表显示
  void toggleBalanceChart() {
    isDisplayBalanceChart.value = !isDisplayBalanceChart.value;
  }

  /// 从PNL字符串中提取百分比
  String? _extractPercentage(String pnlString) {
    final regex = RegExp(r'\(([^)]+)\)');
    final match = regex.firstMatch(pnlString);
    return match?.group(1);
  }

  //获取金额显示状态
  void _gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        isShowAsset.value = true;
      } else {
        isShowAsset.value = value;
      }
    });
  }

  @override
  void onClose() {
    // 取消事件订阅
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    super.onClose();
  }

  /// 清理余额数据（用户登出时调用）
  void clearBalanceData() {
    try {
      // 退出或切换账号时，先隐藏旧结果并使尚未返回的请求失效。
      _balanceRequestId++;
      hasBalanceData.value = false;
      balanceFailed.value = false;
      isShowDepositCard.value = false;
      // 重置所有余额相关数据
      balance.value = '--';
      balanceUnit.value = '--';
      balancePricing.value = '≈ --';
      pnlValue.value = '--';
      pnlFlag = 0;
      isShowAsset.value = false;
      isDisplayBalanceChart.value = false;

    } catch (e) {
    }
  }
}
