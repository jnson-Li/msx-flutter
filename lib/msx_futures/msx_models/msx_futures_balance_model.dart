import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

class MSXFuturesBalanceModel {
  factory MSXFuturesBalanceModel.fromBalance(MSXFuturesBalance m) {
    return MSXFuturesBalanceModel.fromMap(m.toMap());
  }
  /// 可用余额
  String availableBalance = "";

  /// 可用余额（基础值）：合约“可用”计算以此字段为准
  String availableBalanceBase = "";

  /// 可用币种
  String coin = "";

  /// 逐仓冻结保证金
  String isolatedMargin = "";

  /// 全仓冻结保证金
  String crossedMargin = "";

  ///委托保证金
  String openOrderMarginFrozen = "";

  /// 钱包余额
  String walletBalance = "";

  /// 体验金
  String bonus = "";

  ///抵扣金
  String coupon = "";
  
  MSXFuturesBalanceModel({
    required this.availableBalance,
    this.availableBalanceBase = "",
    required this.coin,
    required this.isolatedMargin,
    required this.crossedMargin,
    required this.openOrderMarginFrozen,
    required this.walletBalance,
    required this.bonus,
    required this.coupon,
  });

  factory MSXFuturesBalanceModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesBalanceModel(
      availableBalance: map['availableBalance'] ?? '',
      availableBalanceBase: map['availableBalanceBase'] ?? '',
      coin: map['coin'] ?? '',
      isolatedMargin: map['isolatedMargin'] ?? '',
      crossedMargin: map['crossedMargin'] ?? '',
      openOrderMarginFrozen: map['openOrderMarginFrozen'] ?? '',
      walletBalance: map['walletBalance'] ?? '',
      bonus: map['bonus'] ?? '',
      coupon: map['coupon'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'availableBalance': availableBalance,
      'availableBalanceBase': availableBalanceBase,
      'coin': coin,
      'isolatedMargin': isolatedMargin,
      'crossedMargin': crossedMargin,
      'openOrderMarginFrozen': openOrderMarginFrozen,
      'walletBalance': walletBalance,
      'bonus': bonus,
      'coupon': coupon,
    };
  }
}
