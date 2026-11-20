import 'package:decimal/decimal.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';

extension MSXFuturesLeaderOrderModelEx on MSXFuturesLeaderOrderModel {
  // 转为持仓model,便于计算
  MSXFuturesPositionModel toPostionModel() {
    var m = MSXFuturesPositionModel.init();
    m.symbol = symbolName;
    m.openMargin = "$openMargin";
    m.isolatedMargin = positionMargin;
    m.positionType = positionType;
    m.positionSide = positionSide;
    m.leverage = positionLeverage;
    m.entryPrice = positionEntryPrice;
    m.openOrderMarginFrozen = "$openMargin";
    m.positionSize = positionContracts;
    m.closeOrderSize = "$closeOrderSize";
    m.triggerProfitPrice = triggerProfitPrice;
    m.triggerStopPrice = triggerStopPrice;
    m.triggerPriceType = triggerPriceType;
    m.leaderAccountId = leaderAccountId;
    return m;
  }
}

class MSXFuturesLeaderOrderModel {
  /// 可平数量
  double vailableCloseSize = 0.0;

  /// 头像
  String avatar = "";

  /// 平仓均价
  double closePrice = 0.0;

  /// 平仓仓位数量(已平仓位数量)
  double closeSize = 0.0;

  /// 平仓时间
  int closeTime = 0;

  /// 持仓均价
  double entryPrice = 0.0;

  /// 手续费
  double fee = 0.0;

  /// 跟随订单数
  int followOrderCount = 0;
  int id = 0;

  /// 跟单员（子账号id）
  int? accountId;

  /// 交易员
  String leaderNickname = "";
  int? leaderAccountId;

  /// 带单员头像
  String leaderHeadImgUrl = '';

  /// 杠杆
  int openLeverage = 0;
  int leverage = 0;

  /// 开仓初始保证金
  double openMargin = 0.0;

  double isolatedMargin = 0.0;

  /// 开仓均价
  double openPrice = 0.0;

  /// 开仓仓位数量(明细)
  double openSize = 0.0;

  /// 历史仓位
  // double closeSize = 0.0;

  /// 开仓时间
  int openTime = 0;

  /// orderId
  int orderId = 0;

  /// 持仓方向:LONG;SHORT
  String positionSide = "";

  /// 持仓数量
  double positionSize = 0.0;

  /// 仓位类型:CROSSED(全仓);ISOLATED(逐仓)
  String positionType = "";

  /// 收益率,已乘100。（当前带单需前端自行实时计算）
  double profitRate = 0.0;

  /// 已实现盈亏
  double realizedPnl = 0.0;

  /// 交易对
  String symbolName = ""; // 明细用symbolName
  String symbol = ""; // 汇总用symbol

  /// 跟单trackNo
  String trackNo = '';

  /// 触发价格类型:LATEST_PRICE,MARK_PRICE
  /// todo: zoe 明细传的是数字，记得区分
  String triggerPriceType = "";

  /// 止盈价
  double triggerProfitPrice = 0.0;

  /// 止损价
  double triggerStopPrice = 0.0;

  /// 合约类型 （推送)
  String contractType = '';

  /// 已实现盈亏 （推送)
  String realizedProfit = '';

  /// 平仓订单占用
  double closeOrderSize = 0.0;

  // 保留 HTTP/WS 的原始张数供交易使用，旧展示调用仍可读取数值字段。
  final String? _positionSizeText;
  final String? _entryPriceText;
  final String? _openPriceText;
  final String? _isolatedMarginText;

  String get positionEntryPrice {
    final raw = _entryPriceText ?? entryPrice.toString();
    return Decimal.tryParse(raw) == Decimal.zero
        ? _openPriceText ?? openPrice.toString()
        : raw;
  }

  String get positionMargin => _isolatedMarginText ?? isolatedMargin.toString();
  String get positionContracts => _positionSizeText ?? positionSize.toString();
  int get positionLeverage => openLeverage > 0 ? openLeverage : leverage;

  MSXFuturesLeaderOrderModel({
    required this.vailableCloseSize,
    required this.avatar,
    required this.closeOrderSize,
    required this.closePrice,
    required this.closeSize,
    required this.closeTime,
    required this.entryPrice,
    String? entryPriceText,
    required this.fee,
    required this.followOrderCount,
    required this.id,
    required this.leaderNickname,
    this.leaderAccountId,
    this.leaderHeadImgUrl = '',
    this.accountId,
    required this.openLeverage,
    required this.leverage,
    required this.openMargin,
    required this.isolatedMargin,
    String? isolatedMarginText,
    required this.openPrice,
    String? openPriceText,
    required this.openSize,
    required this.openTime,
    required this.orderId,
    required this.positionSide,
    required this.positionSize,
    String? positionSizeText,
    required this.positionType,
    required this.profitRate,
    required this.realizedPnl,
    required this.symbolName,
    required this.symbol,
    required this.trackNo,
    required this.triggerPriceType,
    required this.triggerProfitPrice,
    required this.triggerStopPrice,
    required this.contractType,
    required this.realizedProfit,
  })  : _positionSizeText = positionSizeText,
        _entryPriceText = entryPriceText,
        _openPriceText = openPriceText,
        _isolatedMarginText = isolatedMarginText;

  MSXFuturesLeaderOrderModel copyWith({
    double? vailableCloseSize,
    String? avatar,
    double? closeOrderSize,
    double? closePrice,
    double? closeSize,
    int? closeTime,
    double? entryPrice,
    double? fee,
    int? followOrderCount,
    int? id,
    String? leaderNickname,
    int? leaderAccountId,
    String? leaderHeadImgUrl,
    int? accountId,
    int? openLeverage,
    int? leverage,
    double? openMargin,
    double? isolatedMargin,
    double? openPrice,
    double? openSize,
    int? openTime,
    int? orderId,
    String? positionSide,
    double? positionSize,
    String? positionType,
    double? profitRate,
    double? realizedPnl,
    String? symbolName,
    String? symbol,
    String? trackNo,
    String? triggerPriceType,
    double? triggerProfitPrice,
    double? triggerStopPrice,
    String? contractType,
    String? realizedProfit,
  }) {
    return MSXFuturesLeaderOrderModel(
      vailableCloseSize: vailableCloseSize ?? this.vailableCloseSize,
      avatar: avatar ?? this.avatar,
      closeOrderSize: closeOrderSize ?? this.closeOrderSize,
      closePrice: closePrice ?? this.closePrice,
      closeSize: closeSize ?? this.closeSize,
      closeTime: closeTime ?? this.closeTime,
      entryPrice: entryPrice ?? this.entryPrice,
      entryPriceText: entryPrice == null ? _entryPriceText : null,
      fee: fee ?? this.fee,
      followOrderCount: followOrderCount ?? this.followOrderCount,
      id: id ?? this.id,
      leaderNickname: leaderNickname ?? this.leaderNickname,
      leaderAccountId: leaderAccountId ?? this.leaderAccountId,
      leaderHeadImgUrl: leaderHeadImgUrl ?? this.leaderHeadImgUrl,
      accountId: accountId ?? this.accountId,
      openLeverage: openLeverage ?? this.openLeverage,
      leverage: leverage ?? this.leverage,
      openMargin: openMargin ?? this.openMargin,
      isolatedMargin: isolatedMargin ?? this.isolatedMargin,
      isolatedMarginText: isolatedMargin == null ? _isolatedMarginText : null,
      openPrice: openPrice ?? this.openPrice,
      openPriceText: openPrice == null ? _openPriceText : null,
      openSize: openSize ?? this.openSize,
      openTime: openTime ?? this.openTime,
      orderId: orderId ?? this.orderId,
      positionSide: positionSide ?? this.positionSide,
      positionSize: positionSize ?? this.positionSize,
      positionSizeText: positionSize == null ? _positionSizeText : null,
      positionType: positionType ?? this.positionType,
      profitRate: profitRate ?? this.profitRate,
      realizedPnl: realizedPnl ?? this.realizedPnl,
      symbolName: symbolName ?? this.symbolName,
      symbol: symbol ?? this.symbol,
      trackNo: trackNo ?? this.trackNo,
      triggerPriceType: triggerPriceType ?? this.triggerPriceType,
      triggerProfitPrice: triggerProfitPrice ?? this.triggerProfitPrice,
      triggerStopPrice: triggerStopPrice ?? this.triggerStopPrice,
      contractType: contractType ?? this.contractType,
      realizedProfit: realizedProfit ?? this.realizedProfit,
    );
  }

  factory MSXFuturesLeaderOrderModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesLeaderOrderModel(
      vailableCloseSize: double.tryParse('${map['vailableCloseSize']}') ?? 0.0,
      avatar: map['avatar'] ?? '',
      closeOrderSize: double.tryParse('${map['closeOrderSize']}') ?? 0.0,
      closePrice: double.tryParse('${map['closePrice']}') ?? 0.0,
      closeSize: double.tryParse('${map['closeSize']}') ?? 0.0,
      closeTime: int.tryParse('${map['closeTime']}') ?? 0,
      entryPrice: double.tryParse('${map['entryPrice']}') ?? 0.0,
      entryPriceText: map['entryPrice']?.toString(),
      fee: double.tryParse('${map['fee']}') ?? 0.0,
      followOrderCount: int.tryParse('${map['followOrderCount']}') ?? 0,
      id: int.tryParse('${map['id']}') ?? 0,
      leaderNickname: map['leaderNickname'] ?? '',
      leaderAccountId: int.tryParse('${map['leaderAccountId']}'),
      leaderHeadImgUrl: map['leaderHeadImgUrl'] ?? '',
      accountId: int.tryParse('${map['accountId']}'),
      openLeverage: int.tryParse('${map['openLeverage']}') ?? 0,
      leverage: int.tryParse('${map['leverage']}') ?? 0,
      openMargin: double.tryParse('${map['openMargin']}') ?? 0.0,
      isolatedMargin: double.tryParse('${map['isolatedMargin']}') ?? 0.0,
      isolatedMarginText: map['isolatedMargin']?.toString(),
      openPrice: double.tryParse('${map['openPrice']}') ?? 0.0,
      openPriceText: map['openPrice']?.toString(),
      openSize: double.tryParse('${map['openSize']}') ?? 0.0,
      openTime: int.tryParse('${map['openTime']}') ?? 0,
      orderId: int.tryParse('${map['orderId']}') ?? 0,
      positionSide: map['positionSide'] ?? '',
      positionSize: double.tryParse('${map['positionSize']}') ?? 0.0,
      positionSizeText: map['positionSize']?.toString(),
      positionType: map['positionType'] ?? '',
      profitRate: double.tryParse('${map['profitRate']}') ?? 0.0,
      realizedPnl: double.tryParse('${map['realizedPnl']}') ?? 0.0,
      symbolName: map['symbolName'] ?? '',
      symbol: map['symbol'] ?? '',
      trackNo: '${map['trackNo']}',
      triggerPriceType: map['triggerPriceType'].toString() ?? '',
      triggerProfitPrice: double.tryParse('${map['triggerProfitPrice']}') ?? 0.0,
      triggerStopPrice: double.tryParse('${map['triggerStopPrice']}') ?? 0.0,
      contractType: map['contractType'] ?? '',
      realizedProfit: '${int.tryParse('${map['realizedProfit']}') ?? 0}',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vailableCloseSize': vailableCloseSize,
      'avatar': avatar,
      'closeOrderSize': closeOrderSize,
      'closePrice': closePrice,
      'closeSize': closeSize,
      'closeTime': closeTime,
      'entryPrice': _entryPriceText ?? entryPrice,
      'fee': fee,
      'followOrderCount': followOrderCount,
      'id': id,
      'leaderNickname': leaderNickname,
      'leaderAccountId': leaderAccountId,
      'leaderHeadImgUrl': leaderHeadImgUrl,
      'accountId': accountId,
      'openLeverage': openLeverage,
      'leverage': leverage,
      'openMargin': openMargin,
      'isolatedMargin': _isolatedMarginText ?? isolatedMargin,
      'openPrice': _openPriceText ?? openPrice,
      'openSize': openSize,
      'openTime': openTime,
      'orderId': orderId,
      'positionSide': positionSide,
      'positionSize': _positionSizeText ?? positionSize,
      'positionType': positionType,
      'profitRate': profitRate,
      'realizedPnl': realizedPnl,
      'symbolName': symbolName,
      'trackNo': trackNo,
      'triggerPriceType': triggerPriceType,
      'triggerProfitPrice': triggerProfitPrice,
      'triggerStopPrice': triggerStopPrice,
      'symbol': symbol ?? symbolName,
      'contractType': contractType,
      'realizedProfit': realizedProfit,
    };
  }
}
