import 'package:msx/msx_home/msx_model/msx_currency_config.dart';


/// totalUsdtAmount : "1999.9900"
/// totalBtcAmount : "0.02388418"
/// assets : [{"currency":"usdt","currencyId":11,"frozenAmount":"8.1","freeze":null,"lock":null,"copyTrade":null,"trade":null,"withdraw":null,"availableAmount":"1991.89","totalAmount":"1999.99","convertBtcAmount":"0.02388418","convertUsdtAmount":"1999.99"}]
class MSXPayBalanceModel {
  final String? available; // 可用余额
  final String? currency; // 币种，例如 USDT
  String? converCoin;
  MSXCurrencyConfig? currencyConfig;
  //local setting pricing unit
  String? unit;
  String? convertLocalCurrency;
  String? eqPrice;

  MSXPayBalanceModel({
    this.available,
    this.currency,
  });

  factory MSXPayBalanceModel.fromJson(Map<String, dynamic> json) {
    return MSXPayBalanceModel(
      available: json['available'],
      currency: json['currency'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'available': available,
      'currency': currency,
    };
  }
}

class MSXFundAssets {
  MSXFundAssets({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.assets,});

  MSXFundAssets.fromJson(dynamic json) {
    totalUsdtAmount = json['totalUsdtAmount'];
    totalBtcAmount = json['totalBtcAmount'];
    if (json['assets'] != null) {
      assets = [];
      json['assets'].forEach((v) {
        assets?.add(MSXAssets.fromJson(v));
      });
    }
  }
  String? totalUsdtAmount;
  String? totalBtcAmount;
  List<MSXAssets>? assets;
  MSXFundAssets copyWith({  String? totalUsdtAmount,
    String? totalBtcAmount,
    List<MSXAssets>? assets,
  }) => MSXFundAssets(  totalUsdtAmount: totalUsdtAmount ?? this.totalUsdtAmount,
    totalBtcAmount: totalBtcAmount ?? this.totalBtcAmount,
    assets: assets ?? this.assets,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['totalUsdtAmount'] = totalUsdtAmount;
    map['totalBtcAmount'] = totalBtcAmount;
    if (assets != null) {
      map['assets'] = assets?.map((v) => v.toJson()).toList();
    }
    return map;
  }

}

/// currency : "usdt"
/// currencyId : 11
/// frozenAmount : "8.1"
/// freeze : null
/// lock : null
/// copyTrade : null
/// trade : null
/// withdraw : null
/// availableAmount : "1991.89"
/// totalAmount : "1999.99"
/// convertBtcAmount : "0.02388418"
/// convertUsdtAmount : "1999.99"

class MSXAssets {
  MSXAssets({
    this.currency,
    this.currencyId,
    this.frozenAmount,
    this.freeze,
    this.lock,
    this.copyTrade,
    this.trade,
    this.withdraw,
    this.availableAmount,
    this.totalAmount,
    this.convertBtcAmount,
    this.convertUsdtAmount,});

  MSXAssets.fromJson(dynamic json) {
    currency = json['currency'];
    currencyId = json['currencyId'];
    frozenAmount = json['frozenAmount'];
    freeze = json['freeze'];
    lock = json['lock'];
    copyTrade = json['copyTrade'];
    trade = json['trade'];
    withdraw = json['withdraw'];
    availableAmount = json['availableAmount'];
    totalAmount = json['totalAmount'];
    convertBtcAmount = json['convertBtcAmount'];
    convertUsdtAmount = json['convertUsdtAmount'];
  }
  String? currency;
  num? currencyId;
  String? frozenAmount;
  dynamic freeze;
  dynamic lock;
  dynamic copyTrade;
  dynamic trade;
  dynamic withdraw;
  String? availableAmount;
  String? totalAmount;
  String? convertBtcAmount;
  String? convertUsdtAmount;
  String? coinfullName;
  String? coinLogo;
  String? coinConvertAmount;
  MSXAssets copyWith({  String? currency,
    num? currencyId,
    String? frozenAmount,
    dynamic freeze,
    dynamic lock,
    dynamic copyTrade,
    dynamic trade,
    dynamic withdraw,
    String? availableAmount,
    String? totalAmount,
    String? convertBtcAmount,
    String? convertUsdtAmount,
  }) => MSXAssets(  currency: currency ?? this.currency,
    currencyId: currencyId ?? this.currencyId,
    frozenAmount: frozenAmount ?? this.frozenAmount,
    freeze: freeze ?? this.freeze,
    lock: lock ?? this.lock,
    copyTrade: copyTrade ?? this.copyTrade,
    trade: trade ?? this.trade,
    withdraw: withdraw ?? this.withdraw,
    availableAmount: availableAmount ?? this.availableAmount,
    totalAmount: totalAmount ?? this.totalAmount,
    convertBtcAmount: convertBtcAmount ?? this.convertBtcAmount,
    convertUsdtAmount: convertUsdtAmount ?? this.convertUsdtAmount,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['currency'] = currency;
    map['currencyId'] = currencyId;
    map['frozenAmount'] = frozenAmount;
    map['freeze'] = freeze;
    map['lock'] = lock;
    map['copyTrade'] = copyTrade;
    map['trade'] = trade;
    map['withdraw'] = withdraw;
    map['availableAmount'] = availableAmount;
    map['totalAmount'] = totalAmount;
    map['convertBtcAmount'] = convertBtcAmount;
    map['convertUsdtAmount'] = convertUsdtAmount;
    return map;
  }

}
