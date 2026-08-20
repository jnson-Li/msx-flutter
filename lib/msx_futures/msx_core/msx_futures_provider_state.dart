import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_coin_adl_model.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_tips_config_model.dart';

export 'package:msx/msx_futures/msx_core/msx_futures_provider_state_extension.dart';

class MSXFuturesSateNotifier extends StateNotifier<MSXFuturesState> {
  MSXFuturesSateNotifier(MSXKlineMarketType coinType)
      : super(MSXFuturesState.init(coinType));
  // 重置数据
  void clearLastSymbolData(MSXFuturesSymbolModel newSymbolM) {
    final s = state.copyWith(orderSide: state.orderSide);
    if (s.symbolM.symbol == newSymbolM.symbol) {
      return;
    }
    s.triggerPriceInputValue = "";
    s.priceInputFillValue = "";
    s.priceInputValue = "";
    s.isUserClick = false;
    // s.countInputValue = ""; // 不能直接清空, 要更新UI数据
    // s.sliderValue = 0; // 不能直接清空, 要更新UI数据
    // s.isEnabledProfitLoss = false;
    s.isCanPlaceOrder = true;
    if (s.coinType.isUBased == false) {
      s.balanceM = MSXFuturesBalanceModel.fromMap({});
    }
    s.tickerM = MSXFuturesTickertModel.fromMap({});
    s.indexPriceM =
        MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.INDEX);
    s.markPriceM =
        MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.MARK);
    s.fundRateM = MSXFuturesFundRateModel.fromMap({});
    s.symbolLeverList = [];
    s.validCouponList = [];
    // s.futuresPageTypes = MSXJCFuturesPageType.none.defaultSort;
    // 更新
    state = s;
  }

  /// UI数据
  void updateStrategyType(MSXJCAllCoinStrategyType type) {
    state = state.copyWith(strategyType: type);
  }

  void updateOrderSide(MSXPositionDirection side) {
    state = state.copyWith(orderSide: side);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateOrderType(MSXFuturesOrderType type) {
    state = state.copyWith(orderType: type);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateTrackType(MSXJCFuturesTrackType type) {
    state = state.copyWith(trackType: type);
  }

  void updatePriceType(MSXJCCoinSelectedPrice type) {
    state = state.copyWith(priceType: type);
  }

  void updateIsPlanMarketPrice(bool flag) {
    state = state.copyWith(isPlanMarketPrice: flag);
  }

  void updateTriggerPriceInputValue(String value) {
    final price = value.removeGroupingSeparator();
    state = state.copyWith(triggerPriceInputValue: price);
  }

  void updatePriceInputFillValue(String value, bool isUserClick) {
    // final price = state.getFinalStepPrice(value);
    final price =
        state.getFinalStepPrice(value.removeGroupingSeparator() ?? "");
    state = state.copyWith(priceInputFillValue: ""); //清空触发监听事件
    state = state.copyWith(
        priceInputFillValue: price,
        priceInputValue: price,
        isUserClick: isUserClick);
  }

  void updatePriceInputValue(String value) {
    final v = value.removeGroupingSeparator();
    state = state.copyWith(priceInputValue: v);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateCountInputValue(String value) {
    if (state.countInputValue == value) {
      return;
    }
    state = state.copyWith(countInputValue: value);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
  }

  void updateUnitType(MSXUnitType unitType) {
    state = state.copyWith(unitType: unitType);
    updateIsShowLiqPrice(false);
  }

  void updateSliderValue(int value) {
    state = state.copyWith(sliderValue: value);
    updateIsShowLiqPrice(state.isShowLiquidatePrice());
    if (value > 0) {
      updateCountInputValue("");
    }
  }

  void updateIsEnabledProfitLoss(bool value) {
    state = state.copyWith(isEnabledProfitLoss: value);
  }

  void updateIsSelectedActivatePrice(bool value) {
    state = state.copyWith(isSelectedActivatePrice: value);
  }

  void updateCallbackVal(String value) {
    state = state.copyWith(callbackVal: value);
  }

  void updateActivationPrice(String value) {
    state = state.copyWith(activationPrice: value);
  }

  void updateActivationPriceType(MSXJCCoinSelectedPrice value) {
    state = state.copyWith(activationPriceType: value);
  }

  void updateIsCanPlaceOrder(bool value) {
    state = state.copyWith(isCanPlaceOrder: value);
  }

  /// Biz数据
  void updateAllSymbolList(List<MSXFuturesSymbolModel> list) {
    state = state.copyWith(allSymbolList: list);
  }

  void updateAllLeverList(List<MSXFuturesLeverageResult> list) {
    state = state.copyWith(allLeverList: list);
  }

  void updateSymbol(MSXFuturesSymbolModel model) {
    state = state.copyWith(symbolM: model);
  }

  void updateBalanceModelList(List<MSXFuturesBalanceModel> list) {
    state = state.copyWith(balanceModelList: list);
  }

  void updateBalanceM(MSXFuturesBalanceModel balanceM) {
    state = state.copyWith(balanceM: balanceM);

    if (state.balanceModelList.isEmpty) {
      state = state.copyWith(balanceModelList: [balanceM]);
      return;
    }
    final index =
        state.balanceModelList.indexWhere((e) => e.coin == balanceM.coin);
    if (index != -1) {
      state.balanceModelList[index] = balanceM;
      List<MSXFuturesBalanceModel> list = state.balanceModelList
          .map((e) => MSXFuturesBalanceModel.fromMap(e.toMap()))
          .toList();
      state = state.copyWith(balanceModelList: list);
    }
  }

  void updateTicker(MSXFuturesTickertModel m) {
    var dic = <String, MSXFuturesTickertModel>{};
    dic.addAll(state.allCoinTickersMap);
    dic[m.s] = m;
    state = state.copyWith(allCoinTickersMap: dic);
    state = state.copyWith(tickerM: m);
  }

  void updateMarkPrice(MSXFuturesPriceModel m) {
    var dic = <String, MSXFuturesPriceModel>{};
    dic.addAll(state.allMarkPriceMap);
    dic[m.s] = m;
    state = state.copyWith(allMarkPriceMap: dic);
    state = state.copyWith(markPriceM: m);
  }

  void updateIndexPrice(MSXFuturesPriceModel m) {
    var dic = <String, MSXFuturesPriceModel>{};
    dic.addAll(state.allIndexPriceMap);
    dic[m.s] = m;
    state = state.copyWith(allIndexPriceMap: dic);
    state = state.copyWith(indexPriceM: m);
  }

  void updateStepRateM(MSXFuturesUserStepRateModel m) {
    state = state.copyWith(stepRateM: m);
  }

  void updateFundRateM(MSXFuturesFundRateModel m) {
    state = state.copyWith(fundRateM: m);
  }

  void updateProfileInfo(MSXProfileInfo model) {
    state = state.copyWith(profileInfoM: model);
  }

  void updateSymbolLeverList(List<MSXFuturesLeverageModel> list) {
    state = state.copyWith(symbolLeverList: list);
  }

  void updateValidCouponList(List<MSXFuturesCouponModel> list) {
    state = state.copyWith(validCouponList: list);
  }

  void updateBonusConfigList(List<MSXFuturesBounsConfigModel> list) {
    state = state.copyWith(bonusCongList: list);
  }

  void updateAllPositionList(List<MSXFuturesPositionModel> list) {
    state = state.copyWith(allPositionList: list);
  }

  void updateAllLimitMarketEntrustList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allLimitMarketEntrustList: list);
  }

  void updateAllStopPLEntrustList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allStopPLEntrustList: list);
  }

  void updateAllPlanEntrustList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allPlanEntrustList: list);
  }

  void updateAllTrackOrdersList(List<MSXFuturesOrderModel> list) {
    state = state.copyWith(allTrackOrdersList: list);
  }

  void updatePositionAdlList(List<MSXJCFuturesCoinAdlModel> list) {
    state = state.copyWith(positionAdlList: list);
  }

  void updateAllCoinTickerList(List<MSXFuturesTickertModel> list) {
    var dic = <String, MSXFuturesTickertModel>{};
    dic.addAll(state.allCoinTickersMap);
    for (var e in list) {
      dic[e.s] = e;
    }
    state = state.copyWith(allCoinTickersMap: dic);
  }

  void updateAllCoinTicker(MSXFuturesTickertModel model) {
    var dic = state.allCoinTickersMap;
    dic[model.s] = model;
    state = state.copyWith(allCoinTickersMap: dic);
  }

  void updateAllIndexPriceList(List<MSXFuturesPriceModel> list) {
    var dic = <String, MSXFuturesPriceModel>{};
    dic.addAll(state.allIndexPriceMap);
    for (var e in list) {
      dic[e.s] = e;
    }
    state = state.copyWith(allIndexPriceMap: dic);
  }

  void updateAllMarkPriceList(List<MSXFuturesPriceModel> list) {
    var dic = <String, MSXFuturesPriceModel>{};
    dic.addAll(state.allMarkPriceMap);
    for (var e in list) {
      dic[e.s] = e;
    }
    state = state.copyWith(allMarkPriceMap: dic);
  }

  void updateOptionalList(List<String> list) {
    state = state.copyWith(optionalList: list);
  }

  // void updatePlateList(List<MSXPlateConfig> list) {
  //   state = state.copyWith(plateList: list);
  // }
  void updateTrackEntrust(MSXFuturesOrderModel model) {
    state = state.copyWith(trackEntrust: model);
  }

  void updateIsShowLiqPrice(bool isShow) {
    state = state.copyWith(isShowLiqPrice: isShow);
  }

  // List<MSXJCFuturesPageType> futuresPageTypes
  void updateFuturesPageTypes(List<MSXJCFuturesPageType> futuresPageTypes) {
    state = state.copyWith(futuresPageTypes: futuresPageTypes);
  }

  // 更新市场提示配置
  void updateMarketTipsConfig(MSXFuturesMarketTipsConfigModel model) {
    state = state.copyWith(marketTipsConfig: model);
  }
}

class MSXFuturesState {
  MSXFuturesState.init(this.coinType);

  /// UI数据
  // 合约类型
  MSXKlineMarketType coinType = MSXKlineMarketType.uType;
  // 开仓/平仓
  MSXPositionDirection orderSide = MSXPositionDirection.OPEN;
  // 订单种类（默认市价单）
  MSXFuturesOrderType orderType = MSXFuturesOrderType.MARKET;
  // 跟踪委托的比例或者价距
  MSXJCFuturesTrackType trackType = MSXJCFuturesTrackType.ratio;
  // 订单策略
  MSXJCAllCoinStrategyType strategyType = MSXJCAllCoinStrategyType.gtc;
  // 触发价类型
  MSXJCCoinSelectedPrice priceType = MSXJCCoinSelectedPrice.NEW;
  // 计划单是否为市价
  bool isPlanMarketPrice = true;
  // 触发价输入框值
  String triggerPriceInputValue = "";
  // 价格输入框填充值 (点击最新/标记价格填充)
  String priceInputFillValue = "";
  // 价格输入框值
  String priceInputValue = "";
  // 数量输入框值
  String countInputValue = "";
  // 价格填充是不是用户点击的
  bool isUserClick = false;
  // 数量单位类型
  MSXUnitType unitType = MSXUnitType.cont;
  // 滑动条的值
  int sliderValue = 0;
  // 盘口显示类型
  MSXFuturesDepthShowType depthShowType = MSXFuturesDepthShowType.both;
  // 盘口显示价格精度
  // int depthShowPircePrecision = 4;
  // 开启/关闭止盈止损
  bool isEnabledProfitLoss = false;
  // 是否选择了激活价格
  bool isSelectedActivatePrice = false;
  // 回调幅度配置值,大于0
  String callbackVal = "";
  // 激活价格,非必填
  String activationPrice = "";
  // 激活价格的触发价格类型
  MSXJCCoinSelectedPrice activationPriceType = MSXJCCoinSelectedPrice.NEW;

  /// 是否可以下单（默认可以下单）
  bool isCanPlaceOrder = true;

  /// Biz数据
  // 原生所有交易对列表
  List<MSXFuturesSymbolModel> allSymbolList = [];
  // 所有交易对杠杆分层数据
  List<MSXFuturesLeverageResult> allLeverList = [];

  // 交易对Model（当前选中）
  MSXFuturesSymbolModel symbolM = MSXFuturesSymbolModel.fromMap({});
  // 交易对余额
  MSXFuturesBalanceModel balanceM = MSXFuturesBalanceModel.fromMap({});
  // 交易对行情（最新价格）
  MSXFuturesTickertModel tickerM = MSXFuturesTickertModel.fromMap({});
  // 指数价格
  MSXFuturesPriceModel indexPriceM =
      MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.INDEX);
  // 标记价格
  MSXFuturesPriceModel markPriceM =
      MSXFuturesPriceModel.fromMap({}).copyWith(type: MSXJCCoinSelectedPrice.MARK);
  // 阶梯费率
  MSXFuturesUserStepRateModel stepRateM = MSXFuturesUserStepRateModel.fromMap({});
  // 资金费率
  MSXFuturesFundRateModel fundRateM = MSXFuturesFundRateModel.fromMap({});
  // 持仓列表数据（所有交易对）
  List<MSXFuturesPositionModel> allPositionList = [];
  // 当前限价/市价委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allLimitMarketEntrustList = [];
  // 当前止盈止损委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allStopPLEntrustList = [];
  // 当前计划委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allPlanEntrustList = [];
  // 当前跟踪委托列表数据 （所有交易对）
  List<MSXFuturesOrderModel> allTrackOrdersList = [];
  // 杠杆分层数据（当前选中交易对）
  List<MSXFuturesLeverageModel> symbolLeverList = [];
  // 可用优惠券列表 （当前选中交易对）
  List<MSXFuturesCouponModel> validCouponList = [];
  // 体验金配置
  List<MSXFuturesBounsConfigModel> bonusCongList = [];
  // ADL信息（自动减仓）
  List<MSXJCFuturesCoinAdlModel> positionAdlList = [];
  // 所有行情列表(取最新价格)
  Map<String, MSXFuturesTickertModel> allCoinTickersMap = {};
  // 所有标记价格
  Map<String, MSXFuturesPriceModel> allMarkPriceMap = {};
  // 所有指数价格
  Map<String, MSXFuturesPriceModel> allIndexPriceMap = {};
  // 自选列表
  List<String> optionalList = [];
  // 用户信息
  MSXProfileInfo profileInfoM = MSXProfileInfo.fromJson({});
  // 是否是自选
  bool get isOptional {
    if (optionalList.contains(symbolM.symbol)) {
      return true;
    }
    return false;
  }

  /// 用户资金列表
  List<MSXFuturesBalanceModel> balanceModelList = [];

  /// 侧边栏分区列表
  // List<MSXPlateConfig> plateList = [];
  /// 跟踪委托
  MSXFuturesOrderModel trackEntrust = MSXFuturesOrderModel.fromMap({});
  // 是否显示预估强平价格
  bool isShowLiqPrice = false;
  //
  List<MSXJCFuturesPageType> futuresPageTypes = MSXJCFuturesPageType.none.defaultSort;
  // 市场提示配置
  MSXFuturesMarketTipsConfigModel marketTipsConfig =
      MSXFuturesMarketTipsConfigModel.fromMap({});

  MSXFuturesState({
    required this.coinType,
    required this.orderSide,
    required this.orderType,
    required this.trackType,
    required this.strategyType,
    required this.priceType,
    required this.isPlanMarketPrice,
    required this.triggerPriceInputValue,
    required this.priceInputFillValue,
    required this.priceInputValue,
    required this.countInputValue,
    required this.isUserClick,
    required this.unitType,
    required this.sliderValue,
    required this.depthShowType,
    // required this.depthShowPircePrecision,
    required this.isEnabledProfitLoss,
    required this.isSelectedActivatePrice,
    required this.callbackVal,
    required this.activationPrice,
    required this.activationPriceType,
    required this.isCanPlaceOrder,
    required this.allSymbolList,
    required this.allLeverList,
    required this.symbolM,
    required this.balanceM,
    required this.tickerM,
    required this.indexPriceM,
    required this.markPriceM,
    required this.stepRateM,
    required this.fundRateM,
    required this.allPositionList,
    required this.allLimitMarketEntrustList,
    required this.allStopPLEntrustList,
    required this.allPlanEntrustList,
    required this.allTrackOrdersList,
    required this.symbolLeverList,
    required this.validCouponList,
    required this.bonusCongList,
    required this.positionAdlList,
    required this.allCoinTickersMap,
    required this.allMarkPriceMap,
    required this.allIndexPriceMap,
    required this.optionalList,
    required this.profileInfoM,
    required this.balanceModelList,
    required this.trackEntrust,
    required this.isShowLiqPrice,
    // required this.plateList,
    required this.futuresPageTypes,
    required this.marketTipsConfig,
  });

  MSXFuturesState copyWith({
    MSXKlineMarketType? coinType,
    MSXPositionDirection? orderSide,
    MSXFuturesOrderType? orderType,
    MSXJCFuturesTrackType? trackType,
    MSXJCAllCoinStrategyType? strategyType,
    MSXJCCoinSelectedPrice? priceType,
    bool? isPlanMarketPrice,
    String? triggerPriceInputValue,
    String? priceInputFillValue,
    String? priceInputValue,
    String? countInputValue,
    bool? isUserClick,
    MSXUnitType? unitType,
    int? sliderValue,
    MSXFuturesDepthShowType? depthShowType,
    // int? depthShowPircePrecision,
    bool? isEnabledProfitLoss,
    bool? isSelectedActivatePrice,
    String? callbackVal,
    String? activationPrice,
    MSXJCCoinSelectedPrice? activationPriceType,
    bool? isCanPlaceOrder,
    List<MSXFuturesSymbolModel>? allSymbolList,
    List<MSXFuturesLeverageResult>? allLeverList,
    MSXFuturesSymbolModel? symbolM,
    MSXFuturesBalanceModel? balanceM,
    MSXFuturesTickertModel? tickerM,
    MSXFuturesPriceModel? indexPriceM,
    MSXFuturesPriceModel? markPriceM,
    MSXFuturesUserStepRateModel? stepRateM,
    MSXFuturesFundRateModel? fundRateM,
    List<MSXFuturesPositionModel>? allPositionList,
    List<MSXFuturesOrderModel>? allLimitMarketEntrustList,
    List<MSXFuturesOrderModel>? allStopPLEntrustList,
    List<MSXFuturesOrderModel>? allPlanEntrustList,
    List<MSXFuturesOrderModel>? allTrackOrdersList,
    List<MSXFuturesOrderModel>? allEntrustList,
    List<MSXFuturesLeverageModel>? symbolLeverList,
    List<MSXFuturesCouponModel>? validCouponList,
    List<MSXFuturesBounsConfigModel>? bonusCongList,
    List<MSXJCFuturesCoinAdlModel>? positionAdlList,
    Map<String, MSXFuturesTickertModel>? allCoinTickersMap,
    Map<String, MSXFuturesPriceModel>? allMarkPriceMap,
    Map<String, MSXFuturesPriceModel>? allIndexPriceMap,
    List<String>? optionalList,
    MSXProfileInfo? profileInfoM,
    List<MSXFuturesBalanceModel>? balanceModelList,
    MSXFuturesOrderModel? trackEntrust,
    bool? isShowLiqPrice,
    // List<MSXPlateConfig>? plateList,
    List<MSXJCFuturesPageType>? futuresPageTypes,
    MSXFuturesMarketTipsConfigModel? marketTipsConfig,
  }) {
    return MSXFuturesState(
      coinType: coinType ?? this.coinType,
      orderSide: orderSide ?? this.orderSide,
      orderType: orderType ?? this.orderType,
      trackType: trackType ?? this.trackType,
      strategyType: strategyType ?? this.strategyType,
      priceType: priceType ?? this.priceType,
      isPlanMarketPrice: isPlanMarketPrice ?? this.isPlanMarketPrice,
      triggerPriceInputValue:
          triggerPriceInputValue ?? this.triggerPriceInputValue,
      priceInputFillValue: priceInputFillValue ?? this.priceInputFillValue,
      priceInputValue: priceInputValue ?? this.priceInputValue,
      countInputValue: countInputValue ?? this.countInputValue,
      isUserClick: isUserClick ?? this.isUserClick,
      unitType: unitType ?? this.unitType,
      sliderValue: sliderValue ?? this.sliderValue,
      depthShowType: depthShowType ?? this.depthShowType,
      // depthShowPircePrecision: depthShowPircePrecision ?? this.depthShowPircePrecision,
      isEnabledProfitLoss: isEnabledProfitLoss ?? this.isEnabledProfitLoss,
      isSelectedActivatePrice:
          isSelectedActivatePrice ?? this.isSelectedActivatePrice,
      callbackVal: callbackVal ?? this.callbackVal,
      activationPrice: activationPrice ?? this.activationPrice,
      activationPriceType: activationPriceType ?? this.activationPriceType,
      isCanPlaceOrder: isCanPlaceOrder ?? this.isCanPlaceOrder,
      allSymbolList: allSymbolList ?? this.allSymbolList,
      allLeverList: allLeverList ?? this.allLeverList,
      symbolM: symbolM ?? this.symbolM,
      balanceM: balanceM ?? this.balanceM,
      tickerM: tickerM ?? this.tickerM,
      indexPriceM: indexPriceM ?? this.indexPriceM,
      markPriceM: markPriceM ?? this.markPriceM,
      stepRateM: stepRateM ?? this.stepRateM,
      fundRateM: fundRateM ?? this.fundRateM,
      allPositionList: allPositionList ?? this.allPositionList,
      allLimitMarketEntrustList:
          allLimitMarketEntrustList ?? this.allLimitMarketEntrustList,
      allStopPLEntrustList: allStopPLEntrustList ?? this.allStopPLEntrustList,
      allPlanEntrustList: allPlanEntrustList ?? this.allPlanEntrustList,
      allTrackOrdersList: allTrackOrdersList ?? this.allTrackOrdersList,
      symbolLeverList: symbolLeverList ?? this.symbolLeverList,
      validCouponList: validCouponList ?? this.validCouponList,
      bonusCongList: bonusCongList ?? this.bonusCongList,
      positionAdlList: positionAdlList ?? this.positionAdlList,
      allCoinTickersMap: allCoinTickersMap ?? this.allCoinTickersMap,
      allMarkPriceMap: allMarkPriceMap ?? this.allMarkPriceMap,
      allIndexPriceMap: allIndexPriceMap ?? this.allIndexPriceMap,
      optionalList: optionalList ?? this.optionalList,
      profileInfoM: profileInfoM ?? this.profileInfoM,
      balanceModelList: balanceModelList ?? this.balanceModelList,
      // plateList: plateList ?? this.plateList,
      trackEntrust: trackEntrust ?? this.trackEntrust,
      isShowLiqPrice: isShowLiqPrice ?? this.isShowLiqPrice,
      futuresPageTypes: futuresPageTypes ?? this.futuresPageTypes,
      marketTipsConfig: marketTipsConfig ?? this.marketTipsConfig,
    );
  }
}
