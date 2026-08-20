import 'dart:convert';

MSXWalletStockModel jubitWalletStockModelFromJson(String str) =>
    MSXWalletStockModel.fromJson(json.decode(str));

String jubitWalletStockModelToJson(MSXWalletStockModel data) =>
    json.encode(data.toJson());

/// 资产页股票资产数据
class MSXWalletStockModel {
  MSXWalletStockModel({
    required this.totalUsdtAmount,
    required this.totalBtcAmount,
    required this.assets,
  });

  String totalUsdtAmount;
  String totalBtcAmount;
  List<MSXStockAsset> assets;

  factory MSXWalletStockModel.fromJson(Map<dynamic, dynamic> json) =>
      MSXWalletStockModel(
        totalUsdtAmount: json["totalUsdtAmount"] ?? "0",
        totalBtcAmount: json["totalBtcAmount"] ?? "0",
        assets: List<MSXStockAsset>.from(
            (json["assets"] ?? []).map((x) => MSXStockAsset.fromJson(x))),
      );

  Map<dynamic, dynamic> toJson() => {
        "totalUsdtAmount": totalUsdtAmount,
        "totalBtcAmount": totalBtcAmount,
        "assets": List<dynamic>.from(assets.map((x) => x.toJson())),
      };
}

class MSXStockAsset {
  MSXStockAsset({
    required this.isQuote,
    required this.frozenAmount,
    required this.market,
    required this.totalAmount,
    required this.convertBtcAmount,
    required this.convertUsdtAmount,
    required this.freeze,
    required this.stakeFrozenNum,
    required this.trade,
    required this.availableAmount,
    required this.currency,
    required this.marketValue,
    required this.currencyId,
    required this.isStake,
    required this.transferAmount,
  });

  int isQuote; // 是否可作计价货币 1：是  0：否
  String frozenAmount;
  String market; // US:美股 HK:港股
  String totalAmount;
  String convertBtcAmount;
  String convertUsdtAmount;
  String freeze;
  String stakeFrozenNum;
  String trade;
  String availableAmount;
  String currency;
  String marketValue;
  String transferAmount;
  int currencyId;
  int isStake; // 是否可质押 1：是  0：否

  factory MSXStockAsset.fromJson(Map<dynamic, dynamic> json) => MSXStockAsset(
        isQuote: json["isQuote"] ?? 0,
        isStake: json["isStake"] ?? 0,
        frozenAmount: json["frozenAmount"] ?? "0",
        market: json["market"] ?? "",
        totalAmount: json["totalAmount"] ?? "0",
        convertBtcAmount: json["convertBtcAmount"] ?? "0",
        convertUsdtAmount: json["convertUsdtAmount"] ?? "0",
        freeze: json["freeze"] ?? "0",
        stakeFrozenNum: json["stakeFrozenNum"] ?? "0",
        trade: json["trade"] ?? "0",
        availableAmount: json["availableAmount"] ?? "0",
        marketValue: json["marketValue"] ?? "0",
        currency: json["currency"] ?? "",
        currencyId: json["currencyId"] ?? 0,
        transferAmount: json["transferAmount"] ?? "0",
  );

  Map<dynamic, dynamic> toJson() => {
        "isQuote": isQuote,
        "frozenAmount": frozenAmount,
        "market": market,
        "totalAmount": totalAmount,
        "convertBtcAmount": convertBtcAmount,
        "convertUsdtAmount": convertUsdtAmount,
        "freeze": freeze,
        "trade": trade,
        "availableAmount": availableAmount,
        "currency": currency,
        "currencyId": currencyId,
        "transferAmount": transferAmount,
  };
}
