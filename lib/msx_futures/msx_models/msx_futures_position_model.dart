import 'package:msx/msx_futures/msx_models/msx_futures_position_updated_time.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_contract_type.dart';
import 'package:msx/msx_futures/msx_models/msx_rwa_contract_types.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

extension MSXFuturesPositionModelEx on MSXFuturesPositionModel {
  bool get isCrossed => positionType == "CROSSED";

  bool get isIsolated => positionType == "ISOLATED";

  bool get isLong => positionSide == "LONG";

  bool get isShort => positionType == "SHORT";

  /// 是否是永续
  bool get isPerpetual => contractType == "PERPETUAL";

  /// 是否是预测
  bool get isPredict => contractType == "PREDICT";

  /// 与交易对共用明确的交割类型，避免 RWA 仓位被当成交割仓位。
  bool get isDelivery => isFuturesDeliveryContractType(contractType);

  MSXLongShortDirection get longShortType {
    return isLong ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
  }

  // 仓位价值
  String positionValue({required bool isUBased, required String par}) {
    Decimal res = Decimal.zero;
    if (isUBased) {
      res = positionSize.decimal * par.decimal * entryPrice.decimal;
    } else {
      res = positionSize.decimal * par.decimal | entryPrice.decimal;
    }
    return res.toString();
  }

  // 计算仓位起始保证金
  String startMargins({required bool isUBased, required String par}) {
    final entry = entryPrice.decimal;
    if (entry <= Decimal.zero || leverage <= 0) return '0';
    final quantity = (positionSize.decimal * par.decimal).toRational();
    final price = entry.toRational();
    final value = isUBased ? quantity * price : quantity / price;
    return (value / leverage.decimal.toRational())
        .toDecimal(scaleOnInfinitePrecision: 32)
        .toString();
  }

  String singleShowName(BuildContext context) {
    String symbolName = symbol.replaceAll('_', '');
    return symbolName.toUpperCase();
  }

  String futureType(BuildContext context) {
    String contractTypeDec = contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    return contractTypeDec;
  }
}

class MSXFuturesPositionModel {
  MSXFuturesPositionModel.init();

  factory MSXFuturesPositionModel.fromPosition(MSXFuturesPosition position) {
    return MSXFuturesPositionModel.fromMap(position.toMap())
      ..diagnosticWsTraceId = position.diagnosticWsTraceId;
  }

  /// 仅在 WS 处理链路携带的本地关联号，不写入 toMap 或请求参数。
  String? diagnosticWsTraceId;

  /// 服务端持仓更新时间；未知时沿用无时间戳的对账保护。
  int? updatedTime;

  String contactMessage = "";

  /// 是否自动追加保证金
  bool autoMargin = false;

  /// 平仓挂单数量
  String closeOrderSize = "";

  /// 持仓均价
  String entryPrice = "";

  /// 逐仓保证金,全仓保证金
  String isolatedMargin = "";

  /// 开仓初始保证金
  String openMargin = '';

  /// 杠杆倍数
  int leverage = 0;

  /// 持仓方向：LONG;SHORT
  String positionSide = "";

  /// 持仓数量（张）
  String positionSize = "";

  /// 委托单数量
  String origQty = "";

  /// 仓位类型, ISOLATED =逐仓
  String positionType = "";

  /// 已实现盈亏
  String realizedProfit = "";

  /// 交易对
  String symbol = "";

  /// 开仓订单保证金占用
  String openOrderMarginFrozen = "";

  String availableCloseSize = "";

  ///挂单数量(预测合约)
  String openOrderSize = "";
  String contractType = "";
  bool isEffective = false;

  ///止盈止损id
  String profitId = "";

  /// 触发价格类型 1、指数价格 2：标记价格（合理价格）；3：最新价',
  String triggerPriceType = "";

  /// 止盈触发价
  Decimal triggerProfitPrice = Decimal.zero;
  String profitDelegateOrderType = "";
  Decimal profitDelegatePrice = Decimal.zero;

  ///止损触发价
  Decimal triggerStopPrice = Decimal.zero;
  String stopDelegateOrderType = "";
  Decimal stopDelegatePrice = Decimal.zero;

  ///体验金券id
  String specId = "";

  /// 是不是体验金账户
  bool welfareAccount = false;

  Decimal closeProfit = Decimal.zero; //平仓盈亏
  Decimal totalFee = Decimal.zero; //手续费 (开仓手续费+已平仓手续费)
  Decimal totalFundFee = Decimal.zero; //资金费用

  /// 跟单员子账户id
  int? accountId;

  /// 带单员id
  int? leaderAccountId;
  String instrumentId = "";
  MSXStockType? stockType;
  int? assetType;

  MSXFuturesPositionModel({
    required this.contactMessage,
    required this.autoMargin,
    required this.closeOrderSize,
    required this.entryPrice,
    required this.isolatedMargin,
    required this.leverage,
    required this.positionSide,
    required this.positionSize,
    required this.origQty,
    required this.positionType,
    required this.realizedProfit,
    required this.symbol,
    required this.openOrderMarginFrozen,
    required this.availableCloseSize,
    required this.openOrderSize,
    required this.contractType,
    required this.isEffective,
    required this.profitId,
    required this.triggerPriceType,
    required this.triggerProfitPrice,
    required this.triggerStopPrice,
    required this.specId,
    required this.welfareAccount,
    required this.closeProfit,
    required this.totalFee,
    required this.totalFundFee,
    this.leaderAccountId,
    this.accountId,
    this.instrumentId = "",
    this.stockType,
    this.assetType,
    this.updatedTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'updatedTime': updatedTime,
      'contactMessage': contactMessage,
      'autoMargin': autoMargin,
      'closeOrderSize': closeOrderSize,
      'entryPrice': entryPrice,
      'isolatedMargin': isolatedMargin,
      'leverage': leverage,
      'positionSide': positionSide,
      'positionSize': positionSize,
      'origQty': origQty,
      'positionType': positionType,
      'realizedProfit': realizedProfit,
      'symbol': symbol,
      'openOrderMarginFrozen': openOrderMarginFrozen,
      'availableCloseSize': availableCloseSize,
      'openOrderSize': openOrderSize,
      'contractType': contractType,
      'isEffective': isEffective,
      'profitId': profitId,
      'triggerPriceType': triggerPriceType,
      'triggerProfitPrice': triggerProfitPrice.toString(),
      'triggerStopPrice': triggerStopPrice.toString(),
      'profitDelegateOrderType': profitDelegateOrderType,
      'profitDelegatePrice': profitDelegatePrice.toString(),
      'stopDelegateOrderType': stopDelegateOrderType,
      'stopDelegatePrice': stopDelegatePrice.toString(),
      'specId': specId,
      'welfareAccount': welfareAccount,
      'closeProfit': closeProfit.toString(),
      'totalFee': totalFee.toString(),
      'totalFundFee': totalFundFee.toString(),
      'leaderAccountId': leaderAccountId,
      'accountId': accountId,
      'instrumentId': instrumentId,
      'stockType': stockType?.apiValue,
      'assetType': assetType,
    };
  }

  factory MSXFuturesPositionModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesPositionModel(
      updatedTime: parseFuturesPositionUpdatedTime(map['updatedTime']),
      contactMessage: map['contactMessage'].toString() ?? '',
      autoMargin: map['autoMargin'] ?? false,
      closeOrderSize: map['closeOrderSize']?.toString() ?? '',
      entryPrice: map['entryPrice'].toString() ?? '',
      isolatedMargin: map['isolatedMargin'].toString() ?? '',
      leverage: int.tryParse('${map['leverage']}') ?? 0,
      positionSide: map['positionSide'].toString() ?? '',
      positionSize: map['positionSize'].toString() ?? '',
      origQty: map['origQty'].toString() ?? '',
      positionType: map['positionType'].toString() ?? '',
      realizedProfit: map['realizedProfit'].toString() ?? '',
      symbol: map['symbol'].toString() ?? '',
      openOrderMarginFrozen: map['openOrderMarginFrozen'].toString() ?? '',
      availableCloseSize: map['availableCloseSize'].toString() ?? '',
      openOrderSize: map['openOrderSize'].toString() ?? '',
      contractType: map['contractType'].toString() ?? '',
      isEffective: map['isEffective'] ?? false,
      profitId: map['profitId'].toString() ?? '',
      triggerPriceType: map['triggerPriceType'].toString() ?? '',
      triggerProfitPrice: Decimal.tryParse(map['triggerProfitPrice']?.toString() ?? '') ?? Decimal.zero,
      triggerStopPrice: Decimal.tryParse(map['triggerStopPrice']?.toString() ?? '') ?? Decimal.zero,
      specId: map['specId'].toString() ?? '',
      welfareAccount: map['welfareAccount'] ?? false,
      closeProfit: Decimal.tryParse(map['closeProfit']?.toString() ?? '') ?? Decimal.zero,
      totalFee: Decimal.tryParse(map['totalFee']?.toString() ?? '') ?? Decimal.zero,
      totalFundFee: Decimal.tryParse(map['totalFundFee']?.toString() ?? '') ?? Decimal.zero,
      leaderAccountId:
          map['leaderAccountId'] == null ? null : int.tryParse('${map['leaderAccountId']}'),
      accountId: map['accountId'] == null ? null : int.tryParse('${map['accountId']}'),
      instrumentId: map['instrumentId']?.toString() ?? '',
      stockType: MSXStockType.fromApiValue(map['stockType']),
      assetType: int.tryParse(map['assetType']?.toString() ?? ''),
    )
      ..profitDelegateOrderType = map['profitDelegateOrderType']?.toString() ?? ''
      ..profitDelegatePrice = Decimal.tryParse(map['profitDelegatePrice']?.toString() ?? '') ?? Decimal.zero
      ..stopDelegateOrderType = map['stopDelegateOrderType']?.toString() ?? ''
      ..stopDelegatePrice = Decimal.tryParse(map['stopDelegatePrice']?.toString() ?? '') ?? Decimal.zero;
  }
}
