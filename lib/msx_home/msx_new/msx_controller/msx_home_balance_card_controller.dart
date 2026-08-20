import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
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

/// 资产卡片控制器
class MSXHomeBalanceCardController extends GetxController {
  // 资产显示相关
  var isShowAsset = false.obs;
  RxBool isHiden = false.obs;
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
      _requestBalance();
    }
  }

  /// 请求余额分析
  Future<void> _requestBalance() async {
    final result =
        await repository.balanceAnalysis(quoteCurrency: coinConvert, type: 1);
    MSXHomeEventsTracker.trackHomeLoadTime(
      balanceLoadTime: DateTime.now().millisecondsSinceEpoch,
    );
    if (result != null) {
      if (result.totalBalanceBtc != null || result.totalBalanceUsdt != null) {
        _handlerBalanceToUpdateDipsplayView(result.totalBalanceUsdt ?? '0');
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
      //目前去掉内部管理
      try {
        final usdtString = value.totalUsdtAmount ?? '';
        final tmp = value.totalUsdtAmount?.removeDecimal();
        if (tmp != null && tmp.length > 1) {

        } else {
          final tmp = double.parse(usdtString);
          isHiden.value = tmp <= 5;
        }
      } catch (e) {}

      if (value.totalBtcAmount != null) {
        final tmpUnit = MSXConvertRepository().getLegalTenderUnit();
        fiatUnit = tmpUnit;
        final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: 'btc',
            amount: value.totalBtcAmount ?? '',
            fiat: MSXConvertRepository().currency);
        _handlerBalanceToUpdateDipsplayView(value.totalUsdtAmount ?? '0');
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

  ///处理余额少于5U
  void _handlerBalanceToUpdateDipsplayView(String usdtTotal) {
    try {
      MSXAssetsCommon.totalUsdtAmount = usdtTotal;
      var balance = usdtTotal.toDouble();
      if (balance < 5) {
        isShowDepositCard.value = true;
      } else {
        isShowDepositCard.value = false;
      }
      update();
    } catch (e) {}
  }

  void handleAddFound(BuildContext context, {String? coin}) {
    MSXAdjustManager()
        .setAdjustEvent(MSXAdjustCode().initialDeposit, MSXAdEventType.Other);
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
