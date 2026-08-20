import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

extension MSXCopyTradePositionWidgetModelEx on MSXCopyTradePositionWidgetModel {
  // 转为持仓model,便于计算
  MSXFuturesLeaderOrderModel toLeaderModel() {
    double price = entryPrice?.toDouble() ?? 0;
    if (price == 0) {
      price = openPrice?.toDouble() ?? 0;
    }

    double pSize = positionSize?.toDouble() ?? 0;
    if (pSize == 0) {
      pSize = openOrderSize?.toDouble() ?? 0;
    }
    if (pSize == 0) {
      pSize = openSize?.toDouble() ?? 0;
    }

    final order = MSXFuturesLeaderOrderModel(
      vailableCloseSize: availableCloseSize?.toDouble() ?? 0,
      avatar: avatar ?? '',
      closeOrderSize: closeSize?.toDouble() ?? 0,
      closePrice: closePrice?.toDouble() ?? 0,
      closeSize: closeSize?.toDouble() ?? 0,
      closeTime: closeTime ?? 0,
      entryPrice: price,
      fee: fee?.toDouble() ?? 0,
      followOrderCount: followOrderCount ?? 0,
      id: id ?? 0,
      leaderNickname: leaderNickname ?? '',
      openLeverage: openLeverage ?? 0,
      openMargin: openMargin?.toDouble() ?? 0,
      openPrice: openPrice?.toDouble() ?? 0,
      openSize: openSize?.toDouble() ?? 0,
      openTime: openTime ?? 0,
      orderId: orderId ?? 0,
      positionSide: positionSide?.value ?? '',
      positionSize: pSize,
      positionType: positionType?.value ?? '',
      profitRate: profitRate?.toDouble() ?? 0,
      realizedPnl: realizedPnl?.toDouble() ?? 0,
      symbolName: symbol ?? '',
      symbol: symbol ?? '',
      trackNo: trackNo?.toString() ?? '',
      triggerPriceType: triggerPriceType?.triggerPriceType ?? '',
      triggerProfitPrice: stopProfit?.toDouble() ?? 0,
      triggerStopPrice: stopLoss?.toDouble() ?? 0,
      leverage: openLeverage ?? 0,
      isolatedMargin: isolatedMargin?.toDouble() ?? 0,
      contractType: contractType,
      realizedProfit: realizedProfit,
    );
    return order;
  }
}

///  跟单仓位
class MSXCopyTradePositionWidgetModel {
  /// 收益
  num? profit;

  /// 买入数量
  num? buySize;

  /// 当前价格
  num? price;

  /// 开仓仓位数量
  num? openSize;

  num? openOrderSize;

// -> 合约当前

  /// 持仓方向:LONG;SHORT
  MSXLongShortDirection? positionSide;

  /// (现)市场/(合)交易对
  String? symbol;

  /// 仓位类型:CROSSED(全仓);ISOLATED(逐仓)
  MSXPositionType? positionType;

  /// 杠杆
  int? openLeverage;

  /// 交易员
  String? leaderNickname;
  int? leaderAccountId;

  /// 交易员头像
  String? avatar;
  int? accountId;

  /// 持仓数量
  int? positionSize;

  /// 数量单位类型
  MSXUnitType unitType;

  /// (现)买入价格/(合)开仓均价
  num? openPrice;

  /// 可平数量
  num? availableCloseSize;

  /// 开仓初始保证金
  num? openMargin;

  /// 保证金
  num? isolatedMargin;

//
  /// 持仓均价（计算使用）
  num? entryPrice;

  /// 触发价格类型:LATEST_PRICE,MARK_PRICE
  MSXJCCoinSelectedPrice? triggerPriceType;

  /// (现)止盈/(合)止盈价
  num? stopProfit;

  /// (现)止损/(合)止损价
  num? stopLoss;

//
  /// (现)买入时间/(合)开仓时间
  int? openTime;

//
  /// 带单订单id
  int? leaderOrderId;

  /// orderId
  int? orderId;

  /// 跟单trackNo
  int? trackNo;

  int? id;

//
  /// (现)收益率/(合)收益率,已乘100。（当前带单需前端自行实时计算）
  num? profitRate;

  /// 未实现盈亏
  double? unrealisedProfit;

  /// 标记价格
  double? markPrice;

  /// 跟单订单类型
  MSXCopyTradePositionType? orderType;

// -> 合约历史

  /// 已实现盈亏
  num? realizedPnl;

  /// 平仓仓位数量(已平仓位数量)
  num? closeSize;
  num? closeOrderSize;

  /// (合）数量展示 -  计算
  double? closeSizeShowValue;

  /// (现)卖出价格/(合)平仓均价
  num? closePrice;

  /// 手续费
  num? fee;

  /// (现)卖出时间/(合)平仓时间
  int? closeTime;

  /// 跟随订单数
  int? followOrderCount;

  /// 合约市场配置
  MSXFuturesSymbolModel? config;

  /// 强平价 （计算）
  String liqPriceValue = '';

  /// 保证金率 （计算）
  double marginsRate = 0.0;

  /// 合约类型（推送）
  String contractType = '';

  /// 已实现盈亏（推送）
  String realizedProfit = '';

  MSXCopyTradePositionWidgetModel({
    this.profit,
    this.buySize,
    this.price,
    this.openSize,
    this.openOrderSize,
    this.positionSide,
    this.symbol,
    this.positionType,
    this.openLeverage,
    this.leaderNickname,
    this.leaderAccountId,
    this.avatar,
    this.positionSize,
    this.unitType = MSXUnitType.amount,
    this.openPrice,
    this.availableCloseSize,
    this.openMargin,
    this.isolatedMargin,
    this.entryPrice,
    this.triggerPriceType,
    this.stopProfit,
    this.stopLoss,
    this.openTime,
    this.leaderOrderId,
    this.orderId,
    this.trackNo,
    this.id,
    this.profitRate,
    this.unrealisedProfit,
    this.markPrice,
    this.orderType,
    this.realizedPnl,
    this.closeSize,
    this.closeOrderSize,
    this.closePrice,
    this.fee,
    this.closeTime,
    this.followOrderCount,
    this.config,
  });

  static MSXCopyTradePositionWidgetModel fromOrderModel(
    MSXCopyTradeOrderModel model, {
    MSXCopyTradePositionType? orderType,
    MSXFuturesSymbolModel? config,
    required bool isSelf,
  }) {
    return MSXCopyTradePositionWidgetModel(
      profit: model.profit,
      buySize: model.buySize,
      price: model.price,
      openSize: model.openSize,
      openOrderSize: model.openOrderSize,
      positionSide: model.positionSide,
      symbol: model.symbol,
      positionType: model.positionType,
      openLeverage: model.openLeverage,
      leaderNickname: model.leaderNickname,
      leaderAccountId: model.leaderAccountId,
      avatar: model.leaderAvatar,
      positionSize: model.positionSize,
      openPrice: model.openPrice,
      availableCloseSize: model.availableCloseSize,
      openMargin: model.openMargin,
      isolatedMargin: model.isolatedMargin,
      entryPrice: model.entryPrice,
      triggerPriceType: model.triggerPriceType,
      stopProfit: model.stopProfit,
      stopLoss: model.stopLoss,
      openTime: model.openTime,
      leaderOrderId: model.leaderOrderId,
      orderId: model.orderId,
      trackNo: model.trackNo,
      id: model.id,
      profitRate: model.profitRate,
      orderType: orderType,
      realizedPnl: model.realizedPnl,
      closeSize: model.closeSize,
      closeOrderSize: model.closeOrderSize,
      closePrice: model.closePrice,
      fee: model.fee,
      closeTime: model.closeTime,
      followOrderCount: model.followOrderCount,
      config: config,
    );
  }

  MSXCopyTradePositionWidgetModel copyWith({
    num? profit,
    num? buySize,
    num? price,
    num? openSize,
    num? openOrderSize,
    MSXLongShortDirection? positionSide,
    String? symbol,
    MSXPositionType? positionType,
    int? openLeverage,
    String? leaderNickname,
    int? leaderAccountId,
    String? avatar,
    int? positionSize,
    MSXUnitType? unitType,
    num? openPrice,
    num? availableCloseSize,
    num? openMargin,
    num? entryPrice,
    MSXJCCoinSelectedPrice? triggerPriceType,
    num? stopProfit,
    num? stopLoss,
    int? openTime,
    int? leaderOrderId,
    int? orderId,
    int? trackNo,
    int? id,
    num? profitRate,
    double? unrealisedProfit,
    double? markPrice,
    MSXCopyTradePositionType? orderType,
    bool? isSelf,
    num? realizedPnl,
    num? closeSize,
    num? closeOrderSize,
    num? closePrice,
    num? fee,
    int? closeTime,
    int? followOrderCount,
    MSXFuturesSymbolModel? config,
  }) {
    return MSXCopyTradePositionWidgetModel(
      profit: profit ?? this.profit,
      buySize: buySize ?? this.buySize,
      price: price ?? this.price,
      openSize: openSize ?? this.openSize,
      openOrderSize: openOrderSize ?? this.openOrderSize,
      positionSide: positionSide ?? this.positionSide,
      symbol: symbol ?? this.symbol,
      positionType: positionType ?? this.positionType,
      openLeverage: openLeverage ?? this.openLeverage,
      leaderNickname: leaderNickname ?? this.leaderNickname,
      leaderAccountId: leaderAccountId ?? this.leaderAccountId,
      avatar: avatar ?? this.avatar,
      positionSize: positionSize ?? this.positionSize,
      unitType: unitType ?? this.unitType,
      openPrice: openPrice ?? this.openPrice,
      availableCloseSize: availableCloseSize ?? this.availableCloseSize,
      openMargin: openMargin ?? this.openMargin,
      isolatedMargin: isolatedMargin ?? this.isolatedMargin,
      entryPrice: entryPrice ?? this.entryPrice,
      triggerPriceType: triggerPriceType ?? this.triggerPriceType,
      stopProfit: stopProfit ?? this.stopProfit,
      stopLoss: stopLoss ?? this.stopLoss,
      openTime: openTime ?? this.openTime,
      leaderOrderId: leaderOrderId ?? this.leaderOrderId,
      orderId: orderId ?? this.orderId,
      trackNo: trackNo ?? this.trackNo,
      id: id ?? this.id,
      profitRate: profitRate ?? this.profitRate,
      unrealisedProfit: unrealisedProfit ?? this.unrealisedProfit,
      markPrice: markPrice ?? this.markPrice,
      orderType: orderType ?? this.orderType,
      realizedPnl: realizedPnl ?? this.realizedPnl,
      closeSize: closeSize ?? this.closeSize,
      closeOrderSize: closeOrderSize ?? this.closeOrderSize,
      closePrice: closePrice ?? this.closePrice,
      fee: fee ?? this.fee,
      closeTime: closeTime ?? this.closeTime,
      followOrderCount: followOrderCount ?? this.followOrderCount,
      config: config ?? this.config,
    );
  }
}
