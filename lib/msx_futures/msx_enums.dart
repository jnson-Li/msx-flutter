import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

export 'package:msx/msx_futures/msx_core/msx_futures_enum_extension.dart';

/// 合约杠杆类型
enum MSXLeverageType {
  ISOLATED, //逐仓
  CROSS; // 全仓

  // 仓位模式：CROSSED 全仓、ISOLATED 逐仓
  String get positionType {
    switch (this) {
      case MSXLeverageType.ISOLATED:
        return "ISOLATED";
      case MSXLeverageType.CROSS:
        return "CROSSED";
    }
  }

  String get positionEventType {
    switch (this) {
      case MSXLeverageType.ISOLATED:
        return "逐仓";
      case MSXLeverageType.CROSS:
        return "全仓";
    }
  }
}

// 仓位方向
enum MSXPositionDirection {
  OPEN, //开仓
  CLOSE //平仓
}

// 多空方向
enum MSXLongShortDirection {
  LONG("LONG"), //多头
  SHORT("SHORT"); //空头

  const MSXLongShortDirection(this.value);

  final String value;

  static MSXLongShortDirection? fromSting(dynamic value) =>
      MSXLongShortDirection.values.firstOrNullWhere(
        (element) => element.value == value,
      );

  String l10String(BuildContext context) {
    switch (this) {
      case MSXLongShortDirection.LONG:
        return context.l10n().jc_make_long;
      case MSXLongShortDirection.SHORT:
        return context.l10n().jc_make_short;
    }
  }
}

// 买卖方向
enum MSXOrderSideDirection {
  BUY("BUY"),
  SELL("SELL"); //空头

  const MSXOrderSideDirection(this.value);

  final String value;

  static MSXOrderSideDirection fromSting(dynamic value) =>
      MSXOrderSideDirection.values.firstOrNullWhere((element) => element.value == value) ??
      MSXOrderSideDirection.BUY;
}

enum MSXFuturesOrderType {
  MARKET(0), // 市价单
  LIMIT(1), // 限价单
  TRIGGER(2), // 计划委托
  POST_ONLY(3), // 只做Maker
  TRACKING(4); // 跟踪委托

  const MSXFuturesOrderType(this.value);

  final int value;

  static MSXFuturesOrderType? fromInt(dynamic value) =>
      MSXFuturesOrderType.values.firstOrNullWhere((element) => element.value == value);

  String showText(BuildContext context) {
    switch (this) {
      case MSXFuturesOrderType.LIMIT:
        return context.l10n().limit_order;
      case MSXFuturesOrderType.MARKET:
        return context.l10n().market_order;
      case MSXFuturesOrderType.TRIGGER:
        return context.l10n().futures_trigger;
      case MSXFuturesOrderType.POST_ONLY:
        return context.l10n().futures_order_type_only;
      case MSXFuturesOrderType.TRACKING:
        return context.l10n().futures_tracking;
    }
  }

  String eventName() {
    switch (this) {
      case MSXFuturesOrderType.LIMIT:
        return 'limit';
      case MSXFuturesOrderType.MARKET:
        return 'market';
      case MSXFuturesOrderType.TRIGGER:
        return 'entrust';
      case MSXFuturesOrderType.POST_ONLY:
        return 'maketonly';
      case MSXFuturesOrderType.TRACKING:
        return 'trackorder';
    }
  }
}

enum MSXJCFuturesTrackType {
  ratio(0), // 比例
  distance(1); // 价距

  const MSXJCFuturesTrackType(this.value);

  final int value;

  static MSXJCFuturesTrackType? fromInt(dynamic value) =>
      MSXJCFuturesTrackType.values.firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXJCFuturesTrackType.ratio:
        return context.l10n().futures_tracking_ratio;
      case MSXJCFuturesTrackType.distance:
        return context.l10n().futures_tracking_distance;
    }
  }

  String noInputTips(BuildContext context) {
    switch (this) {
      // 请输入比例
      case MSXJCFuturesTrackType.ratio:
        return context.l10n().futures_tracking_ratio_tips;
      // 请输入价距
      case MSXJCFuturesTrackType.distance:
        return context.l10n().futures_tracking_distance_tips;
    }
  }

  // 回调幅度配置 1 比例 2 固定,可用值:FIXED,PROPORTION
  String get callbackType {
    switch (this) {
      case MSXJCFuturesTrackType.ratio:
        return "PROPORTION"; // 比例
      case MSXJCFuturesTrackType.distance:
        return "FIXED"; // 固定的
    }
  }
}

// 盘口显示类型
enum MSXFuturesDepthShowType { both, asks, bids }

enum MSXUnderlyingType { U_BASED, COIN_BASED }

enum MSXContractType {
  // 永续
  PERPETUAL,
  // 预测
  PREDICT,
  CURRENT_WEEK,
  CURRENT_MONTH,
  CURRENT_QUARTER,
  NEXT_WEEK,
  NEXT_MONTH,
  NEXT_QUARTER
}

enum MSXFuturesType {
  /// U本位合约 永续
  uFuturesPerpetual,

  /// 交割U本位合约
  uFuturesDelivery,

  /// U预测合约
  uFuturesPrediction,

  /// 币本位合约 永续
  coinFuturesPerpetual,

  /// 交割币本位合约
  coinFuturesDelivery,

  /// 模拟U本位
  demoUFuturesPerpetual,

  /// 模拟币本位
  demoCoinFuturesPerpetual;
}

enum MSXUnitType {
  /// 张
  cont(1),

  /// 数量
  amount(2),

  ///成本价值
  costValue(3),

  /// 名义价值
  nominalValue(4);

  final int value;

  const MSXUnitType(this.value);

  static MSXUnitType fromInt(dynamic value, {MSXUnitType defaultUnit = MSXUnitType.cont}) =>
      MSXUnitType.values.firstOrNullWhere((element) => element.value == value) ?? defaultUnit;

  /// 转化为APP对应的枚举
  String appLocalValue(MSXKlineMarketType coinType) {
    switch (this) {
      case MSXUnitType.cont:
        return "cont";
      case MSXUnitType.amount:
        if (coinType.isCoinMode == true) {
          return "ukind";
        }
        return "currency";
      case MSXUnitType.costValue:
        return "costValue";
      case MSXUnitType.nominalValue:
        if (coinType.isCoinMode == true) {
          return "currency";
        }
        return "ukind";
    }
  }
}

/// 止盈止损排序类型枚举
enum MSXFuturesTpslSortType {
  commission(0),

  /// 委托时间
  takeProfitTrigger(1),

  /// 止盈触发升序，先触发的先显示
  stopLossTrigger(2);

  /// 止损触发降序，先触发得先显示
  final int value;

  const MSXFuturesTpslSortType(this.value);

  static MSXFuturesTpslSortType? fromInt(int value) =>
      MSXFuturesTpslSortType.values.firstOrNullWhere((element) => element.value == value);

  //获取标题头
  String getTypeName(BuildContext context) {
    switch (this) {
      case MSXFuturesTpslSortType.commission:
        return context.l10n().futures_tpsl_commission_time;
      case MSXFuturesTpslSortType.takeProfitTrigger:
        return context.l10n().futures_tpsl_take_profit_trigger_time;
      case MSXFuturesTpslSortType.stopLossTrigger:
        return context.l10n().futures_tpsl_stop_loss_trigger_time;
    }
  }
}
