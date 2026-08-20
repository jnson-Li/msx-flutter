import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_dialog/msx_event_contract_activate_dialog.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_dialog/msx_event_order_confirm_dialog.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_currency_model.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_event_trade/msx_event_trade_repository.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_dialog/msx_event_cooling_off_dialog.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_check_status.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_trade_model.dart';

class MSXEventTradingOrderModel {
  String symbol;
  bool isHigher;
  String price;
  String amount;
  String rate;
  String bonus;
  int time;
  int date;
  int id;

  MSXEventTradingOrderModel({
    required this.symbol,
    required this.isHigher,
    required this.price,
    required this.amount,
    required this.rate,
    required this.bonus,
    required this.time,
    required this.date,
    required this.id,
  });

  factory MSXEventTradingOrderModel.fromModel(MSXEventTradeOrderData data) {
    var payoutRate = data.payoutRate ?? 0;
    MSXEventTradingOrderModel model = MSXEventTradingOrderModel(
        symbol: data.symbol ?? '',
        isHigher: data.direction == 'HIGHER',
        price: data.strikePrice?.toDecimalString(scale: 2) ?? '0',
        amount: data.stakeAmount?.toDecimalString(scale: 2) ?? '0',
        rate: '${payoutRate * 100}%',
        bonus: data.pnl?.toDecimalString(scale: 2) ?? '0',
        time: data.durationSeconds! * 1000,
        date: data.createdTime ?? 0,
        id: data.id ?? 0);
    return model;
  }
}

class MSXEventTradingController extends GetxController
    with GetTickerProviderStateMixin, SpotPrivateListener {
  final RxList<String> timeUnitList = RxList([]);
  static const List<int> _amountOptions = [10, 50, 100, 200, 250];
  static const String _PERCENTAGE_BASE = "100";
  static const String _DECIMAL_ONE = "1";

  final Rx<MSXEventCurrencyModel?> currentSymbolConfig = Rx<MSXEventCurrencyModel?>(null);
  final RxInt timeUnitIndex = RxInt(0);
  final RxString amount = RxString("0");
  final RxString radioHigher = RxString("0");
  final RxString radioLower = RxString("0");
  final RxString pnlHigher = RxString("0");
  final RxString pnlLower = RxString("0");

  final RxDouble available = RxDouble(0);
  final RxList<MSXEventTradingOrderModel> orderList = RxList<MSXEventTradingOrderModel>();
  final RxList<MSXEventCurrencyModel> currencyList = RxList<MSXEventCurrencyModel>();
  final Rx<MSXEventTradeRealtimeModel?> realtimeConfig = Rx<MSXEventTradeRealtimeModel?>(null);

  final RefreshController refreshController = RefreshController(initialRefresh: false);
  final ScrollController scrollController = ScrollController();
  final MSXMiniKlineMarketController miniKlineController = MSXMiniKlineMarketController();
  late TabController tabController;

  final focusNode = FocusNode();
  final TextEditingController textEditingController = TextEditingController();
  final MSXEventTradeRepository _eventTradeRepository = MSXEventTradeRepository();
  final MSXWalletRepository _walletRepository = MSXWalletRepository();

  MSXEventCheckStatusModel? _eventStatus;

  List<String> get amountList => _amountOptions.map((e) => e.toString()).toList();

  final BuildContext context;

  MSXEventTradingController({required this.context}) {
    tabController = TabController(length: 1, vsync: this);
  }

  int? fromId;
  bool hasMore = false;

  @override
  Future<void> onInit() async {
    super.onInit();
    await _initializeData(isRefresh: true);
    stopWs();
    startWs();
  }

  /// 初始化数据
  Future<void> _initializeData({bool isRefresh = false}) async {
    await getPaymentRate();
    getOpenOrderList(isRefresh: isRefresh);
    getAvailableBalance();
  }


  void getOpenOrderList({bool isRefresh = false}) {
    int? fromId = !isRefresh && orderList.isNotEmpty ? orderList.last.id : null;
    _eventTradeRepository
        .getOpenOrderList(symbol: currentSymbolConfig.value?.symbol, fromId: fromId)
        .then((MSXEventTradeOrderModel? list) {
      if (list != null) {
        if (isRefresh) {
          orderList.clear();
        }
        var data = list.items?.map((e) => MSXEventTradingOrderModel.fromModel(e)).toList();
        if (data?.isNotEmpty == true) {
          orderList.addAll(data!);
        }
        if (list.hasNext != true) {
          refreshController.loadNoData();
        }
        if (isRefresh) {
          refreshController.refreshCompleted();
        } else {
          refreshController.loadComplete();
        }
      }
    }).whenComplete(() {

    });
  }

  changeSymbol(MSXEventCurrencyModel model) {
    currentSymbolConfig.value = model;
    miniKlineController.changeMiniKChartSymbol('1', model.symbol);
    _changeTimeUnit(0);
  }

  getPaymentRate() async {
    var c = await _eventTradeRepository.getAllRate();
    currencyList.assignAll(transformRateModelListToCurrencyModelList(c));
    if (currencyList.isNotEmpty) {
      currentSymbolConfig.value = currencyList.first;
      miniKlineController.changeMiniKChartSymbol('1', currentSymbolConfig.value!.symbol);
      var periodList = currentSymbolConfig.value!.periodList;
      timeUnitList.value = periodList.map((e) {
        var period = e.period;
        if (period == 60) {
          return "1m";
        } else if (period == 300) {
          return "5m";
        } else if (period == 900) {
          return "15m";
        } else if (period == 1800) {
          return "30m";
        } else if (period == 3600) {
          return "1h";
        } else if (period == 86400) {
          return "1d";
        }
        return "";
      }).toList();
      _changeTimeUnit(0);
    }
  }

  void _changeTimeUnit(int index) {
    if (currentSymbolConfig.value == null || 
        currentSymbolConfig.value!.periodList.isEmpty ||
        index >= currentSymbolConfig.value!.periodList.length) {
      return;
    }
    
    timeUnitIndex.value = index;
    final periodList = currentSymbolConfig.value!.periodList[index].directionList;
    
    MSXEventDirectionModel? higher = periodList.firstWhereOrNull((e) => e.direction == 1);
    MSXEventDirectionModel? lower = periodList.firstWhereOrNull((e) => e.direction == -1);
    
    Decimal higherDecimal = Decimal.parse(higher?.payRate ?? "0");
    Decimal higherDecimalPresent = higherDecimal * Decimal.parse(_PERCENTAGE_BASE);
    radioHigher.value = higherDecimalPresent.toString();
    
    Decimal lowerDecimal = Decimal.parse(lower?.payRate ?? "0");
    Decimal lowerDecimalPresent = lowerDecimal * Decimal.parse(_PERCENTAGE_BASE);
    radioLower.value = lowerDecimalPresent.toString();
    
    updatePnl();
  }

  List<MSXEventCurrencyModel> transformRateModelListToCurrencyModelList(
      List<MSXEventTradeRateModel?> rateList) {
    Map<String, Map<String, Map<String, MSXEventTradeRateModel>>> groupedData = {};
    Map<String, Map<String, dynamic>> symbolData = {};

    // 按照 symbol -> period -> direction 进行分组
    for (MSXEventTradeRateModel? rate in rateList) {
      if (rate == null) continue;

      final symbol = rate.symbol ?? '';
      final period = rate.period.toString() ?? '';
      final direction = rate.direction.toString() ?? '';

      if (!groupedData.containsKey(symbol)) {
        groupedData[symbol] = {};
      }
      if (!symbolData.containsKey(symbol)) {
        symbolData[symbol] = {};
      }

      if (!groupedData[symbol]!.containsKey(period)) {
        groupedData[symbol]![period] = {};
      }
      symbolData[symbol]!["symbolId"] = rate.symbolId;
      symbolData[symbol]!["displaySymbol"] = rate.displaySymbol;
      groupedData[symbol]![period]![direction] = rate;
    }

    // 构造最终的数据结构
    List<MSXEventCurrencyModel> result = [];
    groupedData.forEach((symbol, periodMap) {
      List<MSXEventPeriodModel> periods = [];
      periodMap.forEach((period, directionMap) {
        List<MSXEventDirectionModel> directions = [];
        directionMap.forEach((direction, rateModel) {
          directions.add(MSXEventDirectionModel(
            direction: direction.toInt(),
            payRate: rateModel.payRate ?? "0",
            minStakeAmount: rateModel.minStakeAmount ?? '0',
            maxStakeAmount: rateModel.maxStakeAmount ?? '0',
          ));
        });

        periods.add(MSXEventPeriodModel(
          period: period.toInt(),
          directionList: directions,
        ));
      });

      result.add(MSXEventCurrencyModel(
        symbol: symbol,
        symbolId: symbolData[symbol]!["symbolId"],
        displaySymbol: symbolData[symbol]!["displaySymbol"],
        periodList: periods.sortedBy((e) => e.period),
      ));
    });

    return result;
  }

  @override
  void dispose() {
    focusNode.dispose();
    textEditingController.dispose();
    scrollController.dispose();
    refreshController.dispose();
    miniKlineController.dispose();
    super.dispose();
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  /// 刷新数据
  void onRefresh() async {
    try {
      await _initializeData(isRefresh: true);
    } catch (e) {
      refreshController.refreshFailed();
    }
  }

  void onLoading() async {
    getOpenOrderList();
  }

  /// 更新选中的时间单位
  void updateTimeUnit(int index) {
    _changeTimeUnit(index);
  }

  /// 更新金额
  void updateAmount(String amountStr) {
    final double? value = double.tryParse(amountStr);
    if (value != null) {
      amount.value = amountStr.toDecimalString(scale: 2) ?? "0";
      updatePnl();
    }
  }

  /// 设置预设金额
  void setPresetAmount(int index) {
    if (index >= 0 && index < _amountOptions.length) {
      final amountValue = _amountOptions[index].toDouble();
      amount.value = amountValue.toDecimalString(scale: 2) ?? "0";
      textEditingController.text = amountValue.toDecimalString(scale: 2, isNeedGroupSeparator: false) ?? "0";
      updatePnl();
    }
  }

  void updatePnl() {
    Decimal amountDecimal = Decimal.parse(textEditingController.text);
    Decimal payRateHigher = Decimal.parse(radioHigher.value);
    Decimal payRateDecimalHigher = (payRateHigher / Decimal.parse("100")).toDecimal();
    Decimal pnlHigherDecimal = amountDecimal * (payRateDecimalHigher + Decimal.one);
    Decimal payRateLower = Decimal.parse(radioLower.value);

    Decimal payRateDecimalLower =
        (payRateLower / Decimal.parse("100")).toDecimal();
    Decimal pnlLowerDecimal =
        amountDecimal * (payRateDecimalLower + Decimal.one);
    pnlHigher.value = pnlHigherDecimal.toDouble().toDecimalString(scale: 2) ?? "0";
    pnlLower.value = pnlLowerDecimal.toDouble().toDecimalString(scale: 2) ?? "0";
  }

  bool canOnClick(bool isHigher) {
    Decimal amountDecimal = Decimal.parse(textEditingController.text);
    Decimal minStakeAmountDecimal = Decimal.parse(currentSymbolConfig
            .value?.periodList[timeUnitIndex.value].directionList[0].minStakeAmount ??
        '0');
    Decimal maxStakeAmountDecimal = Decimal.parse(currentSymbolConfig
            .value?.periodList[timeUnitIndex.value].directionList[0].maxStakeAmount ??
        '0');
    Decimal availableBalanceDecimal = Decimal.parse(available.value.toString());
    if (amountDecimal < minStakeAmountDecimal) {
      XCMToast.error(context.l10n().event_trading_min_order_amount_error);
      return false;
    } else if (amountDecimal > maxStakeAmountDecimal) {
      XCMToast.error(context.l10n().event_trading_max_order_amount_error);
      return false;
    } else if (amountDecimal > availableBalanceDecimal) {
      XCMToast.error(context.l10n().insufficient_balance);
      return false;
    }
    return true;
  }

  void onClick(BuildContext context, bool isHigher) {
    Decimal radioPresent =
        Decimal.parse(isHigher ? radioHigher.value : radioLower.value);
    Decimal payRateDecimal =
        (radioPresent / Decimal.parse("100")).toDecimal();
    Decimal amountDecimal = Decimal.parse(textEditingController.text);
    Decimal earnings = amountDecimal * payRateDecimal;

    MSXEventOrderData orderData = MSXEventOrderData(
        symbol: currentSymbolConfig.value?.displayName ?? '',
        timeUnit: timeUnitList[timeUnitIndex.value],
        quantity: '${amount.value} USDT',
        bonusPaymentRate:
            '${isHigher ? radioHigher.value : radioLower.value}%',
        estimatedEarnings: '+${earnings.toDouble().toDecimalString(scale: 2)} USDT',
        paymentAccount: 'Spot Account',
        profit: '');
    showEventOrderConfirmDialog(context, orderData: orderData, onConfirm: () {
      _trackEventOrderConfirm(isHigher);

      MSXLoading.show();
      MSXEventPeriodModel? period = currentSymbolConfig.value?.periodList[timeUnitIndex.value];
      Decimal payRateDecimal = (radioPresent / Decimal.parse("100")).toDecimal();
      //1.风控检查
      _eventTradeRepository
          .preCheck(
              symbol: currentSymbolConfig.value?.symbol ?? '',
              durationSeconds: period?.period,
              amount: textEditingController.text.toDouble())
          .then((value) {
        if (value?.canTrade == false) {
          MSXLoading.dismiss();
          if (value?.button == "COLD" && value?.coldExpireTime != null) {
            showEventCoolingOffDialog(context, endTime: value!.coldExpireTime!);
          } else if (value?.tip?.isNotEmpty == true) {
            XCMToast.error(value?.tip);
          }
          return;
        }
        _eventTradeRepository.createOrder({
          "symbol": currentSymbolConfig.value?.symbol ?? '',
          "direction": isHigher ? "HIGHER" : "LOWER",
          "stakeAmount": textEditingController.text.toDouble(),
          "payoutRate": payRateDecimal.toDouble(),
          "durationSeconds": period?.period
        }).then((value) {
          if (value != null) {
            // 创建订单成功
            XCMToast.success(context.l10n().delegated_successfully);
            getOpenOrderList(isRefresh: true);
            getAvailableBalance();
          }
        }).whenComplete(() {
          MSXLoading.dismiss();
        });
      }).catchError((error) {
        MSXLoading.dismiss();
      });
    });
  }

  /// 确认下单点击埋点
  void _trackEventOrderConfirm(bool isHigher) {
    MSXEventsTrackUtil.track('event_contract_order_confirm', properties: {
      'event_contract_name': currentSymbolConfig.value?.symbol ?? '',
      'predict_direction': isHigher ? '看涨' : '看跌',
      'time_interval': timeUnitList.value.isNotEmpty
          ? timeUnitList.value[timeUnitIndex.value]
          : '',
      'order_amount': amount.value,
      'payout_rate': isHigher ? radioHigher.value : radioLower.value,
      'estimate_earnings': isHigher ? pnlHigher.value : pnlLower.value,
    });
  }

  /// 检查事件合约状态
  Future<void> checkEventStatus(BuildContext context, {bool isForceCheck = false}) async {
    if (_eventStatus != null && !isForceCheck) return;
    _eventStatus = await _eventTradeRepository.checkEventStatus();

    if (_eventStatus?.opened != true) {
      // 合约未开启, 显示激活弹窗
      showEventContractActivateDialog(context, onActivateSuccess: (dialogContext) {
        MSXLoading.show();
        _eventTradeRepository.openEventTrade().then((value) {
          if (value) {
            checkEventStatus(context, isForceCheck: true);
          }
          if (Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        }).whenComplete(() {
          MSXLoading.dismiss();
        });
      });
    } else if (_eventStatus?.cooldownActive == true) {
      showEventCoolingOffDialog(context, endTime: _eventStatus?.cooldownExpireTime ?? 0);
    } else if (_eventStatus?.tradable == false) {
      // todo 不可交易，
      if (_eventStatus?.tip?.isNotEmpty == true) {
        XCMToast.error(_eventStatus?.tip ?? '');
      }
    } else {
      // 开始交易，接着处理相关逻辑
    }
  }

  //当日实时统计与阈值快照
  void getRealtime({bool showLoading = false}) async {
    if (showLoading) {
      MSXLoading.show();
    }
    _eventTradeRepository.getRealtime().then((value) {
      if (value != null) {
        realtimeConfig.value = value;
      }
    }).whenComplete(() {
      if (showLoading) {
        MSXLoading.dismiss();
      }
    });
  }

  void getAvailableBalance() async {
    var balance = await _walletRepository.getSpotAssetData(convert: '', currencies: 'usdt');
    if (balance != null && balance.assets?.isNotEmpty == true) {
      var asset = balance.assets?.firstWhere((element) => element?.currency == 'usdt');
      if (asset != null) {
        available.value = asset.availableAmount?.toDouble() ?? 0;
      }
    }
  }

  @override
  void didReceiveEventOrderChange(SpotPrivateWsManager manager, MSXEventTradeOrderData order) {
    getOpenOrderList(isRefresh: true);
  }

  /// 开始订阅
  void startWs() {
    var listenKey = MSXUserInfoManager().getUserInfo()?.token;
    if (listenKey != null) {
      SpotPrivateWsManager()
          .addChannel(SpotPrivateTopic(SpotPrivateEvent.fundEvent), listenKey: listenKey);
      SpotPrivateWsManager().addListener(this);
    }
  }

  /// 停止订阅
  void stopWs() {
    var listenKey = MSXUserInfoManager().getUserInfo()?.token;
    if (listenKey != null) {
      SpotPrivateWsManager()
          .removeChannel(SpotPrivateTopic(SpotPrivateEvent.fundEvent), listenKey: listenKey);
      SpotPrivateWsManager().removeListener(this);
    }
  }
}
