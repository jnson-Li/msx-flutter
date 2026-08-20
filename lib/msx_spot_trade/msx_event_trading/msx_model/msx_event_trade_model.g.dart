// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'msx_event_trade_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MSXEventTradeStatsModel _$MSXEventTradeStatsModelFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradeStatsModel(
      totalPnl: json['totalPnl'] as num?,
      totalOrders: (json['totalOrders'] as num?)?.toInt(),
      winRate: json['winRate'] as num?,
      totalStakeAmount: json['totalStakeAmount'] as num?,
      totalProfit: json['totalProfit'] as num?,
      totalLoss: json['totalLoss'] as num?,
    );

Map<String, dynamic> _$MSXEventTradeStatsModelToJson(
        MSXEventTradeStatsModel instance) =>
    <String, dynamic>{
      'totalPnl': instance.totalPnl,
      'totalOrders': instance.totalOrders,
      'winRate': instance.winRate,
      'totalStakeAmount': instance.totalStakeAmount,
      'totalProfit': instance.totalProfit,
      'totalLoss': instance.totalLoss,
    };

MSXEventTradeRateModel _$MSXEventTradeRateModelFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradeRateModel(
      id: (json['id'] as num?)?.toInt(),
      symbolId: (json['symbolId'] as num?)?.toInt(),
      symbol: json['symbol'] as String?,
      displaySymbol: json['displaySymbol'] as String?,
      period: (json['period'] as num?)?.toInt(),
      direction: (json['direction'] as num?)?.toInt(),
      payRate: json['payRate'] as String?,
      minStakeAmount: json['minStakeAmount'] as String?,
      maxStakeAmount: json['maxStakeAmount'] as String?,
    );

Map<String, dynamic> _$MSXEventTradeRateModelToJson(
        MSXEventTradeRateModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'symbolId': instance.symbolId,
      'symbol': instance.symbol,
      'displaySymbol': instance.displaySymbol,
      'period': instance.period,
      'direction': instance.direction,
      'payRate': instance.payRate,
      'minStakeAmount' : instance.minStakeAmount,
      'maxStakeAmount' : instance.maxStakeAmount,
    };

MSXEventTradeRealtimeModel _$MSXEventTradeRealtimeModelFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradeRealtimeModel(
      dailyLoss: json['dailyLoss'] as num?,
      dailyCount: (json['dailyCount'] as num?)?.toInt(),
      dailyProfit: json['dailyProfit'] as num?,
      openPositions: (json['openPositions'] as num?)?.toInt(),
      dailyMaxLossThreshold: json['dailyMaxLossThreshold'] as num?,
      dailyMaxCountThreshold: (json['dailyMaxCountThreshold'] as num?)?.toInt(),
      dailyMaxProfitThreshold: json['dailyMaxProfitThreshold'] as num?,
      maxPositionThreshold: json['maxPositionThreshold'] as num?,
      extremeMarketThreshold: json['extremeMarketThreshold'] as num?,
      poolWarnThreshold: json['poolWarnThreshold'] as num?,
      poolStopThreshold: json['poolStopThreshold'] as num?,
      poolBalance: json['poolBalance'] as num?,
    );

Map<String, dynamic> _$MSXEventTradeRealtimeModelToJson(
        MSXEventTradeRealtimeModel instance) =>
    <String, dynamic>{
      'dailyLoss': instance.dailyLoss,
      'dailyCount': instance.dailyCount,
      'dailyProfit': instance.dailyProfit,
      'openPositions': instance.openPositions,
      'dailyMaxLossThreshold': instance.dailyMaxLossThreshold,
      'dailyMaxCountThreshold': instance.dailyMaxCountThreshold,
      'dailyMaxProfitThreshold': instance.dailyMaxProfitThreshold,
      'maxPositionThreshold': instance.maxPositionThreshold,
      'extremeMarketThreshold': instance.extremeMarketThreshold,
      'poolWarnThreshold': instance.poolWarnThreshold,
      'poolStopThreshold': instance.poolStopThreshold,
      'poolBalance': instance.poolBalance,
    };

MSXEventTradePreCheckModel _$MSXEventTradePreCheckModelFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradePreCheckModel(
      canTrade: json['canTrade'] as bool?,
      button: json['button'] as String?,
      tip: json['tip'] as String?,
      dailyLoss: json['dailyLoss'] as num?,
      dailyProfit: json['dailyProfit'] as num?,
      coldExpireTime: (json['coldExpireTime'] as num?)?.toInt(),
      dailyCount: (json['dailyCount'] as num?)?.toInt(),
      openPositions: (json['openPositions'] as num?)?.toInt(),
      extremeMarketFlag: json['extremeMarketFlag'] as bool?,
      poolWarn: json['poolWarn'] as bool?,
      poolStop: json['poolStop'] as bool?,
    );

Map<String, dynamic> _$MSXEventTradePreCheckModelToJson(
        MSXEventTradePreCheckModel instance) =>
    <String, dynamic>{
      'canTrade': instance.canTrade,
      'button': instance.button,
      'tip': instance.tip,
      'dailyLoss': instance.dailyLoss,
      'dailyProfit': instance.dailyProfit,
      'coldExpireTime': instance.coldExpireTime,
      'dailyCount': instance.dailyCount,
      'openPositions': instance.openPositions,
      'extremeMarketFlag': instance.extremeMarketFlag,
      'poolWarn': instance.poolWarn,
      'poolStop': instance.poolStop,
    };

MSXEventTradeCreateOrderModel _$MSXEventTradeCreateOrderModelFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradeCreateOrderModel(
      orderId: (json['orderId'] as num?)?.toInt(),
      clientOrderId: json['clientOrderId'] as String?,
      symbol: json['symbol'] as String?,
      stakeAmount: json['stakeAmount'] as num?,
      payoutRate: json['payoutRate'] as num?,
      strikePrice: json['strikePrice'] as num?,
      createdTime: (json['createdTime'] as num?)?.toInt(),
      expireTime: (json['expireTime'] as num?)?.toInt(),
      status: json['status'] as String?,
    );

Map<String, dynamic> _$MSXEventTradeCreateOrderModelToJson(
        MSXEventTradeCreateOrderModel instance) =>
    <String, dynamic>{
      'orderId': instance.orderId,
      'clientOrderId': instance.clientOrderId,
      'symbol': instance.symbol,
      'stakeAmount': instance.stakeAmount,
      'payoutRate': instance.payoutRate,
      'strikePrice': instance.strikePrice,
      'createdTime': instance.createdTime,
      'expireTime': instance.expireTime,
      'status': instance.status,
    };

MSXEventTradeOrderModel _$MSXEventTradeOrderModelFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradeOrderModel(
      hasNext: json['hasNext'] as bool?,
      hasPrev: json['hasPrev'] as bool?,
      items: (json['items'] as List<dynamic>?)
          ?.map((e) =>
              MSXEventTradeOrderData.fromJson(e as Map<String, dynamic>))
          .toList(),
    )..totalPage = (json['totalPage'] as num?)?.toInt();

Map<String, dynamic> _$MSXEventTradeOrderModelToJson(
        MSXEventTradeOrderModel instance) =>
    <String, dynamic>{
      'hasNext': instance.hasNext,
      'hasPrev': instance.hasPrev,
      'totalPage': instance.totalPage,
      'items': instance.items,
    };

MSXEventTradeOrderData _$MSXEventTradeOrderDataFromJson(
        Map<String, dynamic> json) =>
    MSXEventTradeOrderData(
      id: (json['id'] as num?)?.toInt(),
      bizId: json['bizId'] as String?,
      uid: (json['uid'] as num?)?.toInt(),
      accountId: (json['accountId'] as num?)?.toInt(),
      tenantId: (json['tenantId'] as num?)?.toInt(),
      symbol: json['symbol'] as String?,
      indexSymbol: json['indexSymbol'] as String?,
      direction: json['direction'] as String?,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      expireTime: (json['expireTime'] as num?)?.toInt(),
      createdTime: (json['createdTime'] as num?)?.toInt(),
      updatedTime: (json['updatedTime'] as num?)?.toInt(),
      stakeAmount: json['stakeAmount'] as num?,
      stakeCurrency: json['stakeCurrency'] as String?,
      clientOrderId: json['clientOrderId'] as String?,
      payoutRate: json['payoutRate'] as num?,
      expectedReturnAmount: json['expectedReturnAmount'] as num?,
      strikePrice: json['strikePrice'] as num?,
      settlePrice: json['settlePrice'] as num?,
      settleTime: (json['settleTime'] as num?)?.toInt(),
      pnl: json['pnl'] as num?,
      result: json['result'] as String?,
      status: json['status'] as String?,
      riskSnapshot: json['riskSnapshot'] as Map<String, dynamic>?,
      ext: json['ext'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$MSXEventTradeOrderDataToJson(
        MSXEventTradeOrderData instance) =>
    <String, dynamic>{
      'id': instance.id,
      'bizId': instance.bizId,
      'uid': instance.uid,
      'accountId': instance.accountId,
      'tenantId': instance.tenantId,
      'symbol': instance.symbol,
      'indexSymbol': instance.indexSymbol,
      'direction': instance.direction,
      'durationSeconds': instance.durationSeconds,
      'expireTime': instance.expireTime,
      'createdTime': instance.createdTime,
      'updatedTime': instance.updatedTime,
      'stakeAmount': instance.stakeAmount,
      'stakeCurrency': instance.stakeCurrency,
      'clientOrderId': instance.clientOrderId,
      'payoutRate': instance.payoutRate,
      'expectedReturnAmount': instance.expectedReturnAmount,
      'strikePrice': instance.strikePrice,
      'settlePrice': instance.settlePrice,
      'settleTime': instance.settleTime,
      'pnl': instance.pnl,
      'result': instance.result,
      'status': instance.status,
      'riskSnapshot': instance.riskSnapshot,
      'ext': instance.ext,
    };
