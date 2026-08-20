import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

import 'package:msx/msx_pay/msx_pay/msx_tool/msx_price_calculator_tool.dart';

class MSXPayAssetOverviewModel {
  final String? totalUsdtAmount;
  final String? totalBtcAmount;
  final List<MSXPayAssetItemModel>? assets;

  MSXPayAssetOverviewModel({
    this.totalUsdtAmount,
    this.totalBtcAmount,
    this.assets,
  });

  factory MSXPayAssetOverviewModel.fromJson(Map<String, dynamic> json) {
    return MSXPayAssetOverviewModel(
      totalUsdtAmount: json['totalUsdtAmount'],
      totalBtcAmount: json['totalBtcAmount'],
      assets: (json['assets'] as List?)
          ?.map((e) => MSXPayAssetItemModel.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalUsdtAmount': totalUsdtAmount,
      'totalBtcAmount': totalBtcAmount,
      'assets': assets?.map((e) => e.toJson()).toList(),
    };
  }
}

class MSXPayAssetItemModel {
  final String? currency;
  final int? currencyId;

  final String? frozenAmount;
  final String? availableAmount;
  final String? totalAmount;

  final String? convertBtcAmount;
  final String? convertUsdtAmount;

  final String? freeze;
  final String? lock;
  final String? copyTrade;
  final String? trade;
  final String? withdraw;

  final int? paySort;

  MSXPriceInfo? priceInfo;
  MSXCurrencyConfig? currencyConfig;

  MSXPayAssetItemModel(
      {this.currency,
      this.currencyId,
      this.frozenAmount,
      this.availableAmount,
      this.totalAmount,
      this.convertBtcAmount,
      this.convertUsdtAmount,
      this.freeze,
      this.lock,
      this.copyTrade,
      this.trade,
      this.withdraw,
      this.paySort});

  factory MSXPayAssetItemModel.fromJson(Map<String, dynamic> json) {
    return MSXPayAssetItemModel(
      currency: json['currency'],
      currencyId: json['currencyId'],
      frozenAmount: json['frozenAmount'],
      availableAmount: json['availableAmount'],
      totalAmount: json['totalAmount'],
      convertBtcAmount: json['convertBtcAmount'],
      convertUsdtAmount: json['convertUsdtAmount'],
      freeze: json['freeze']?.toString(),
      lock: json['lock']?.toString(),
      copyTrade: json['copyTrade']?.toString(),
      trade: json['trade']?.toString(),
      withdraw: json['withdraw']?.toString(),
      paySort: json['paySort'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currency': currency,
      'currencyId': currencyId,
      'frozenAmount': frozenAmount,
      'availableAmount': availableAmount,
      'totalAmount': totalAmount,
      'convertBtcAmount': convertBtcAmount,
      'convertUsdtAmount': convertUsdtAmount,
      'freeze': freeze,
      'lock': lock,
      'copyTrade': copyTrade,
      'trade': trade,
      'withdraw': withdraw,
      'paySort': paySort
    };
  }
}
