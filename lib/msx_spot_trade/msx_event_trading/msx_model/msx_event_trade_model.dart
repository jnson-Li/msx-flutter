import 'package:json_annotation/json_annotation.dart';
part 'msx_event_trade_model.g.dart';

@JsonSerializable()
class MSXEventTradeStatsModel {
  num? totalPnl;
  int? totalOrders;
  num? winRate;
  num? totalStakeAmount;
  num? totalProfit;
  num? totalLoss;

  MSXEventTradeStatsModel(
      {this.totalPnl,
      this.totalOrders,
      this.winRate,
      this.totalStakeAmount,
      this.totalProfit,
      this.totalLoss});

  factory MSXEventTradeStatsModel.fromJson(Map<String, dynamic> json) =>
      _$MSXEventTradeStatsModelFromJson(json);

  Map<String, dynamic> toJson() => _$MSXEventTradeStatsModelToJson(this);
}

@JsonSerializable()
class MSXEventTradeRateModel {
  int? id;
  int? symbolId;
  String? symbol;
  String? displaySymbol;
  int? period;
  int? direction;
  String? payRate;
  String? minStakeAmount;
  String? maxStakeAmount;

  MSXEventTradeRateModel(
      {this.id,
      this.symbolId,
      this.symbol,
      this.displaySymbol,
      this.period,
      this.direction,
      this.payRate,
      this.minStakeAmount,
      this.maxStakeAmount});

  factory MSXEventTradeRateModel.fromJson(Map<String, dynamic> json) =>
      _$MSXEventTradeRateModelFromJson(json);

  Map<String, dynamic> toJson() => _$MSXEventTradeRateModelToJson(this);
}

@JsonSerializable()
class MSXEventTradeRealtimeModel {
  // 当日累计损失
  num? dailyLoss;
  // 当日交易次数
  int? dailyCount;
  // 当日累计盈利
  num? dailyProfit;
  //当前持仓数量
  int? openPositions;
  // 每日最大损失阈值
  num? dailyMaxLossThreshold;
  // 每日最大交易次数阈值
  int? dailyMaxCountThreshold;
  //每日最大盈利阈值
  num? dailyMaxProfitThreshold;
  // 最大持仓数量阈值
  num? maxPositionThreshold;
  //极端行情阈值
  num? extremeMarketThreshold;
  // 奖池余额预警阈值
  num? poolWarnThreshold;
  // 奖池余额停止阈值
  num? poolStopThreshold;
  // 当前奖池余额
  num? poolBalance;

  MSXEventTradeRealtimeModel(
      {this.dailyLoss,
      this.dailyCount,
      this.dailyProfit,
      this.openPositions,
      this.dailyMaxLossThreshold,
      this.dailyMaxCountThreshold,
      this.dailyMaxProfitThreshold,
      this.maxPositionThreshold,
      this.extremeMarketThreshold,
      this.poolWarnThreshold,
      this.poolStopThreshold,
      this.poolBalance});

  factory MSXEventTradeRealtimeModel.fromJson(
          Map<String, dynamic> json) =>
      _$MSXEventTradeRealtimeModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$MSXEventTradeRealtimeModelToJson(this);
}

@JsonSerializable()
class MSXEventTradePreCheckModel {
  bool? canTrade;
  String? button;
  String? tip;
  num? dailyLoss;
  num? dailyProfit;
  int? coldExpireTime;
  int? dailyCount;
  int? openPositions;
  bool? extremeMarketFlag;
  bool? poolWarn;
  bool? poolStop;

  MSXEventTradePreCheckModel(
      {this.canTrade,
      this.button,
      this.tip,
      this.dailyLoss,
      this.dailyProfit,
      this.coldExpireTime,
      this.dailyCount,
      this.openPositions,
      this.extremeMarketFlag,
      this.poolWarn,
      this.poolStop});

  factory MSXEventTradePreCheckModel.fromJson(
          Map<String, dynamic> json) =>
      _$MSXEventTradePreCheckModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$MSXEventTradePreCheckModelToJson(this);
}

@JsonSerializable()
class MSXEventTradeCreateOrderModel {
  int? orderId;
  String? clientOrderId;
  String? symbol;
  num? stakeAmount;
  num? payoutRate;
  num? strikePrice;
  int? createdTime;
  int? expireTime;
  String? status;

  MSXEventTradeCreateOrderModel(
      {this.orderId,
      this.clientOrderId,
      this.symbol,
      this.stakeAmount,
      this.payoutRate,
      this.strikePrice,
      this.createdTime,
      this.expireTime,
      this.status});

  factory MSXEventTradeCreateOrderModel.fromJson(
          Map<String, dynamic> json) =>
      _$MSXEventTradeCreateOrderModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$MSXEventTradeCreateOrderModelToJson(this);
}

@JsonSerializable()
class MSXEventTradeOrderModel {
  bool? hasNext;
  bool? hasPrev;
  int? totalPage;
  List<MSXEventTradeOrderData>? items;

  MSXEventTradeOrderModel({this.hasNext, this.hasPrev, this.items});

  factory MSXEventTradeOrderModel.fromJson(Map<String, dynamic> json) =>
      _$MSXEventTradeOrderModelFromJson(json);

  Map<String, dynamic> toJson() => _$MSXEventTradeOrderModelToJson(this);
}

@JsonSerializable()
class MSXEventTradeOrderData {
  int? id;
  String? bizId;
  int? uid;
  int? accountId;
  int? tenantId;
  String? symbol;
  String? indexSymbol;
  String? direction;
  int? durationSeconds;
  int? expireTime;
  int? createdTime;
  int? updatedTime;
  num? stakeAmount;
  String? stakeCurrency;
  String? clientOrderId;
  num? payoutRate;
  num? expectedReturnAmount;
  num? strikePrice;
  num? settlePrice;
  int? settleTime;
  num? pnl;
  String? result;
  String? status;
  Map<dynamic, dynamic>? riskSnapshot;
  Map<dynamic, dynamic>? ext;

  MSXEventTradeOrderData(
      {this.id,
      this.bizId,
      this.uid,
      this.accountId,
      this.tenantId,
      this.symbol,
      this.indexSymbol,
      this.direction,
      this.durationSeconds,
      this.expireTime,
      this.createdTime,
      this.updatedTime,
      this.stakeAmount,
      this.stakeCurrency,
      this.clientOrderId,
      this.payoutRate,
      this.expectedReturnAmount,
      this.strikePrice,
      this.settlePrice,
      this.settleTime,
      this.pnl,
      this.result,
      this.status,
      this.riskSnapshot,
      this.ext});

  factory MSXEventTradeOrderData.fromJson(Map<String, dynamic> json) =>
      _$MSXEventTradeOrderDataFromJson(json);

  Map<String, dynamic> toJson() => _$MSXEventTradeOrderDataToJson(this);

  factory MSXEventTradeOrderData.fromWsJson(Map<String, dynamic> json) =>
      MSXEventTradeOrderData(
        id: json['i'],
        bizId: json['bi'],
        uid: json['ui'],
        accountId: json['ai'],
        tenantId: json['ti'],
        symbol: json['si'],
        indexSymbol: json['s'],
        direction: json['d'],
        durationSeconds: json['ds'],
        expireTime: json['et'],
        createdTime: json['ct'],
        updatedTime: json['ut'],
        stakeAmount: json['sa'],
        stakeCurrency: json['sc'],
        clientOrderId: json['ci'],
        payoutRate: json['pr'],
        expectedReturnAmount: json['era'],
        strikePrice: json['sp'],
        settlePrice: json['sep'],
        settleTime: json['st'],
        pnl: json['pn'],
        result: json['r'],
        status: json['sts'],
      );
}
