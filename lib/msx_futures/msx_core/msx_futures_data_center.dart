import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';

class MSXFuturesDataCenter {
  /// 获取显示数量的精度
  //U本位: 数量单位币时，数量精度取合约面值
  //币本位: 数量单位usd时，数量精度取合约面值，
  static int getCountPrecision({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
  }) {
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    var precision =
        coinType.isUBased ? symbolM.quoteCoinDisplayPrecision : symbolM.baseCoinDisplayPrecision;
    switch (unitType) {
      case MSXUnitType.cont:
        precision = 0;
        break;
      case MSXUnitType.amount:
        precision = symbolM.parPrecision;
        break;
      case MSXUnitType.nominalValue:
      case MSXUnitType.costValue:
        break;
    }
    return precision;
  }

  /// 获取交易对的model
  /// TODO:此函数依赖于futuresStateProvider，可能会出现异常的情况，小心使用
  /// 全局获取市场配置请使用FuturesMarketConfigRepository()相关函数
  static MSXFuturesSymbolModel getSymbolModel({
    required MSXKlineMarketType coinType,
    required String symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allSymbolList;
    final infoItem = list.firstWhereOrNull((e) => e.symbol.toLowerCase() == symbol.toLowerCase());
    if (infoItem == null) {
      return MSXFuturesSymbolModel.fromMap({});
    }
    final m = MSXFuturesSymbolModel.fromNativeModel(infoItem);
    return m;
  }

  /// 获取币种的余额model
  static MSXFuturesBalanceModel? getUserBalance({
    required MSXKlineMarketType coinType,
    required String coin,
  }) {
    final balanceModelList = kGlobalRef.read(futuresStateProvider(type: coinType)).balanceModelList;
    final infoItem = balanceModelList
        .firstWhereOrNull((model) => model.coin.toUpperCase() == coin.toUpperCase());
    return infoItem;
  }

  /// 计算真实可用余额
/* 需求t126456:
逐仓可用调整:
1.可用保证金=Max(0,钱包余额-逐仓位保证金-冻结资产-全仓维持保证金)
所有全仓未实现盈亏>全仓仓位保证金-全仓维持保证金,此比时盈利较多
2.可用保证金=Max(0,钱包余额-全仓仓位保证金-逐仓仓立保证金-冻结资产+所有全仓未实现盈亏)
所有全仓未实现盈亏<全仓仓位保证金-全仓维持保证金,此时盈利较少
3.当用户设置仓位中即包含逐仓又包含全仓,此时使用逐仓可用计算公式

4.可用中全仓未实现盈亏计算规则
PNL(标记价格)<PNL(最新价格),则计算时使用标记价格的未实现盈亏
PNL(最新价格)<PNL(标记价格),则计算时使用最新价格的未实现盈亏
*/
  static String getRealAvailableBalance({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
    required int scale,
  }) {
    var value = getRealAvailableBalanceValue(coinType: coinType, symbolM: symbolM);
    final res = value.scaleString(digits: scale, mode: MSXRoundingMode.floor);
    return res.toString();
  }

  /// 获取 用户真实可用余额值，此指为纯数字，用于计算，不受地域数字格式影响
  /// 整体的计算方法由 getRealAvailableBalance 方法，迁移到本方法中
  static Decimal getRealAvailableBalanceValue({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
  }) {
    final math = MSXFuturesPositionMath(
        coinType: coinType, position: MSXFuturesPositionModel.init(), symbolM: symbolM);
    // 可用中全仓未实现盈亏
    final float = math.mathMinPNL_cross(isContainOwn: true);
    // ∑全仓维持保证金
    final crossMaintainMargin = math.mathMaintainMargins_cross();

    final balanceM = getUserBalance(coinType: coinType, coin: symbolM.buySymble.toLowerCase());
    if (balanceM == null) {
      return 0.decimal;
    }
    var value = balanceM.availableBalance.decimal + float.decimal;

    final fs = kGlobalRef.read(futuresStateProvider(type: coinType));
    final longType = fs.getLeverType(MSXLongShortDirection.LONG);
    final shortType = fs.getLeverType(MSXLongShortDirection.SHORT);
    // 是否都为全仓
    bool isBothCross = longType == MSXLeverageType.CROSS && shortType == MSXLeverageType.CROSS;
    // 所有全仓未实现盈亏>全仓仓位保证金-全仓维持保证金,此比时盈利较多
    if (!isBothCross &&
        (float.decimal >= balanceM.crossedMargin.decimal - crossMaintainMargin.decimal)) {
      value = balanceM.walletBalance.decimal -
          balanceM.isolatedMargin.decimal -
          balanceM.openOrderMarginFrozen.decimal -
          crossMaintainMargin.decimal;
    }
    return MSXDecimalEx.max(value, 0.decimal);
  }

  /// 获取交易对的计算价格： 最新价格/标记价格
  static String getMathPrice({
    required MSXKlineMarketType coinType,
    required String symbol,
    MSXJCCoinSelectedPrice? priceType,
  }) {
    final cachePType = kGlobalRef.read(priceTypeProvider);
    final pType = priceType ?? cachePType;
    var price = "";
    switch (pType) {
      case MSXJCCoinSelectedPrice.NEW:
        final tickersMap = kGlobalRef.read(futuresStateProvider(type: coinType)).allCoinTickersMap;
        price = tickersMap[symbol]?.c ?? "0";
        break;
      case MSXJCCoinSelectedPrice.INDEX:
        final map = kGlobalRef.read(futuresStateProvider(type: coinType)).allIndexPriceMap;
        price = map[symbol]?.p ?? "0";
        break;
      case MSXJCCoinSelectedPrice.MARK:
        final markMap = kGlobalRef.read(futuresStateProvider(type: coinType)).allMarkPriceMap;
        price = markMap[symbol]?.p ?? "0";
        break;
    }
    return price;
  }

  /// 对应单位的数量转为张
  static BigInt getZhang({
    required MSXKlineMarketType coinType,
    required String symbol,
    required String count,
    MSXLongShortDirection? longshortType,
    BigInt? leverage,
    String? inputPrice,
  }) {
    final symbolM = getSymbolModel(coinType: coinType, symbol: symbol);
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    final tickersMap = kGlobalRef.read(futuresStateProvider(type: coinType)).allCoinTickersMap;
    final newestPrice = tickersMap[symbol]?.c ?? "0";
    // count转为张数
    final zhang = MSXUnitConverter.getZhang(
      unitType: unitType,
      sideType: longshortType ?? MSXLongShortDirection.LONG,
      isUBased: coinType.isUBased,
      par: symbolM.contractSize.toString(),
      amounts: count,
      inputPrice: inputPrice ?? newestPrice,
      newestPrice: inputPrice ?? newestPrice,
      leverage: leverage ?? BigInt.one,
    );
    return zhang;
  }

  /// 张转为对应单位的数量
  static String zhangToShowAmounts({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
    required BigInt zhang,
    String? price,
    int leverage = 1,
  }) {
    final unitType = kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
    final par = symbolM.contractSize.toString();
    price ??= MSXFuturesDataCenter.getMathPrice(coinType: coinType, symbol: symbolM.symbol);
    final res = MSXUnitConverter.getShowAmounts(
      unitType: unitType,
      isUBased: symbolM.isUBased,
      zhang: zhang,
      par: par,
      price: price,
      lever: leverage,
    );
    return res;
  }

  /// 持仓数量, 张转为对应单位的数量
  static String zhangToPositionAmounts({
    required MSXKlineMarketType coinType,
    required MSXFuturesPositionModel positionM,
    MSXFuturesSymbolModel? symbolM,
  }) {
    symbolM ??= MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: positionM.symbol);
    final zhang = positionM.positionSize.decimal - positionM.closeOrderSize.decimal;
    final res = MSXFuturesDataCenter.zhangToShowAmounts(
        coinType: coinType, symbolM: symbolM, zhang: zhang.toBigInt(), leverage: 1);
    return res;
  }

  /// 获取交易对的杠杆分层数据
  static List<MSXFuturesLeverageModel> getLeverList({
    required MSXKlineMarketType coinType,
    required String symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allLeverList;
    final result = list.firstWhereOrNull((e) => e.symbol == symbol);
    if (result == null) {
      return [];
    }
    final res = result.leverageBrackets;
    return res;
  }

  /// 获取交易对的所有仓位
  static List<MSXFuturesPositionModel> getPositionList({
    required MSXKlineMarketType coinType,
    String? symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
    if (symbol == null) {
      return list;
    }
    final res = [
      for (final m in list)
        if (m.symbol.toLowerCase() == symbol.toLowerCase()) m
    ];
    return res;
  }

  /// 获取交易对的对应方向的仓位
  static MSXFuturesPositionModel getPositionModel({
    required MSXKlineMarketType coinType,
    required MSXLongShortDirection longshortType,
    required String symbol,
  }) {
    final list = kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
    final m = list.firstWhereOrNull(
      (e) =>
          e.symbol.toLowerCase() == symbol.toLowerCase() &&
          e.welfareAccount == false &&
          e.positionSide == longshortType.value,
    );
    return m ?? MSXFuturesPositionModel.fromMap({});
  }

  // 是否有持仓和挂单
  static bool isHavePositionOrEntrust({
    required MSXKlineMarketType coinType,
    required String symbol,
    MSXLongShortDirection? longshortType,
  }) {
    // 是否有持仓
    final allPositons = kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
    final p = allPositons.firstWhereOrNull((e) {
      bool res = e.symbol.toLowerCase() == symbol.toLowerCase() &&
          e.welfareAccount == false &&
          e.positionSize.decimal > 0.decimal;
      if (longshortType != null) {
        res = res && e.positionSide == longshortType.value;
      }
      return res;
    });
    if (p != null) {
      return true;
    }
    // 是否有委托
    final allOrders = kGlobalRef.read(allEntrustProvider(coinType));
    final order = allOrders.firstWhereOrNull((e) {
      bool res = e.symbol.toLowerCase() == symbol.toLowerCase() && e.welfareAccount == false;
      if (longshortType != null) {
        res = res && e.positionSide == longshortType.value;
      }
      return res;
    });
    if (order != null) {
      return true;
    }
    return false;
  }
}
