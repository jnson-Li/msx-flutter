import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCPositionHistoryModel {
  /// 已平仓的开仓均价
  String? closeOpenPrice;

  /// 平仓量
  String? closePositionSize;

  /// 平仓均价
  String? closePrice;

  /// 已实现盈亏
  String? closeProfit;

  /// 平仓时间
  int? closeTime;

  /// 合约类型：PERPETUAL(永续合约)、PREDICT(预测合约)
  String? contractType;

  ///
  String? id;

  /// 最大持仓量
  String? maxPositionSize;

  /// 开仓时间
  int? openTime;

  /// 持仓方向,LONG 多，SHORT 空（1：多 2：空）
  String? positionSide;

  /// 仓位类型:1(全仓);2(逐仓)
  int? positionType;

  /// 起始杠杠
  int? startLeverage;

  /// 交易对
  String? symbol;
  int? assetType;

  // 破产价格
  String? bankPrice;

  /// 是否是强平单
  bool? force;

  /// 接管：接管资金
  String? liqFund;

  /// 接管：接管份数
  String? liqPositionSize;

  /// 接管：强平价格
  String? liqPrice;

  /// 接管：强平时间
  int? liqTime;

  /// 普通平仓量
  String? normalClosePositionSize;

  /// 普通已实现盈亏 （平仓盈亏）
  String? normalCloseProfit;

  /// 普通最后平仓时间
  int? normalCloseTime;

  MSXJCPositionHistoryModel.fromJson(Map<String, dynamic> json) {
    bankPrice = json['bankPrice'];
    closeOpenPrice = json['closeOpenPrice'];
    closePositionSize = json['closePositionSize'];
    closePrice = json['closePrice'];
    closeProfit = json['closeProfit'];
    closeTime = json['closeTime'];
    contractType = json['contractType'];
    force = json['force'];
    id = json['id'];
    liqFund = json['liqFund'];
    liqPositionSize = json['liqPositionSize'];
    liqPrice = json['liqPrice'];
    liqTime = json['liqTime'];
    maxPositionSize = json['maxPositionSize'];
    normalClosePositionSize = json['normalClosePositionSize'];
    normalCloseProfit = json['normalCloseProfit'];
    normalCloseTime = json['normalCloseTime'];
    openTime = json['openTime'];
    positionSide = json['positionSide'];
    positionType = json['positionType'];
    startLeverage = json['startLeverage'];
    symbol = json['symbol'];
    assetType = int.tryParse(json['assetType']?.toString() ?? '');
  }

  MSXJCPositionHistoryModel({
    required this.bankPrice,
    required this.closeOpenPrice,
    required this.closePositionSize,
    required this.closePrice,
    required this.closeProfit,
    required this.closeTime,
    required this.contractType,
    required this.force,
    required this.id,
    required this.liqFund,
    this.liqPositionSize,
    this.liqPrice,
    required this.liqTime,
    required this.maxPositionSize,
    required this.normalClosePositionSize,
    required this.normalCloseProfit,
    required this.normalCloseTime,
    required this.openTime,
    required this.positionSide,
    required this.positionType,
    required this.startLeverage,
    required this.symbol,
    this.assetType,
  });
}

extension MSXJCPositionHistoryModelEx on MSXJCPositionHistoryModel {
  String singleShowName(BuildContext context) {
    final String contractTypeDec = contractType?.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    final symbolName = symbol?.replaceAll('_', '') ?? '';
    return "${symbolName.toUpperCase()} $contractTypeDec";
  }

  String positionSideName(BuildContext context) {
    // 持仓方向 1：多 2：空
    final value = positionSide == "LONG"
        ? context.l10n().futures_position_long
        : context.l10n().futures_position_short;
    return value;
  }

  Color positionSideBgColor(BuildContext context) {
    // 持仓方向 1：多 2：空
    final value =
        positionSide == "LONG" ? context.cvColors().positive : context.cvColors().negative;
    return value;
  }

  String positionTypeName(BuildContext context) {
    // 仓位类型:1(全仓);2(逐仓)
    return positionType == 1 ? context.l10n().full_warehouse : context.l10n().futures_isolated;
  }

  // 完全平仓 部分平仓
  String closeTypeName(BuildContext context) {
    if (force ?? false) {
      return context.l10n().futures_forceClose_price;
    }
    // 用已平的数量和最大持仓数量比，小于就是部分平仓
    final closePositionSizeDecimal = (closePositionSize ?? "0").decimal;
    final maxPositionSizeDecimal = (maxPositionSize ?? "0").decimal;
    if (closePositionSizeDecimal < maxPositionSizeDecimal) {
      return context.l10n().close_part;
    }
    return context.l10n().close_all;
  }

  List<Color> closeTypeColors(BuildContext context) {
    // 用已平的数量和最大持仓数量比，小于就是部分平仓
    final closePositionSizeDecimal = (closePositionSize ?? "0").decimal;
    final maxPositionSizeDecimal = (maxPositionSize ?? "0").decimal;
    if (closePositionSizeDecimal < maxPositionSizeDecimal) {
      // 部分平仓
      return [context.cvColors().main, context.cvColors().mainA10];
    }
    // 完全平仓
    return [context.cvColors().green, context.cvColors().greenA10];
  }

  // 保证金
  // U本位：
  // release-margin = 开仓价格 *已平仓份数 *单张价值/杠杆
  // 收益率=closeProfit/release-margin
  // 币本位：
  // release-margin = 已平仓份数*单张价值/(开仓价格*杠杆)
  // 收益率=closeProfit/release-margin
  Decimal releaseMargin({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel? symbolModel,
  }) {
    if (startLeverage == 0) {
      return 0.decimal;
    }
    final closeOpenPriceD = closeOpenPrice?.decimal ?? 0.decimal;
    if (closeOpenPriceD == 0.decimal) {
      return 0.decimal;
    }
    final startLeverageD = startLeverage?.decimal ?? 0.decimal;
    if (startLeverageD == 0.decimal) {
      return 0.decimal;
    }
    final closePositionSizeD = closePositionSize?.decimal ?? 0.decimal;
    // 面值从原始字符串解析，避免 double 丢失尾数后影响历史分享收益率。
    final contractSize = symbolModel?.contractSizeString.decimal ?? 0.decimal;
    // 使用 Rational 精确除法，避免经 double 中转丢失保证金精度；除数已在上方校验非零。
    if (coinType.isUBased) {
      return ((closeOpenPriceD * closePositionSizeD * contractSize) /
              startLeverageD)
          .toDecimal(scaleOnInfinitePrecision: 18);
    } else {
      return ((closePositionSizeD * contractSize) /
              (closeOpenPriceD * startLeverageD))
          .toDecimal(scaleOnInfinitePrecision: 18);
    }
  }

  // 收益率
  Decimal roiValue({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel? symbolModel,
  }) {
    final closeProfitD = closeProfit?.decimal ?? 0.decimal;
    if (closeProfitD == 0.decimal) {
      return 0.decimal;
    }
    final margin = releaseMargin(coinType: coinType, symbolModel: symbolModel);
    if (margin == 0.decimal) {
      return 0.decimal;
    }
    return closeProfitD | margin;
  }
}
