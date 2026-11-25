/// 小额资产兑换JU 的Model

class MSXSmallAssetToJuListModel {
  final int maxSwapLimit;
  final String feeRate; // 手续费率

  final List<MSXSmallAssetToJuItemModel>? balances;

  MSXSmallAssetToJuListModel({
    required this.maxSwapLimit,
    required this.feeRate,
    required this.balances,
  });

  factory MSXSmallAssetToJuListModel.fromJson(Map<String, dynamic> json) =>
      MSXSmallAssetToJuListModel(
        maxSwapLimit: json["maxSwapLimit"] ?? 0,
        feeRate: json["feeRate"] ?? "",
        balances: json["balances"] == null
            ? null
            : List<MSXSmallAssetToJuItemModel>.from(json["balances"]
                .map((x) => MSXSmallAssetToJuItemModel.fromJson(x))),
      );

  toJson() => {
        "maxSwapLimit": maxSwapLimit,
        "balances": balances == null
            ? null
            : List<dynamic>.from(balances!.map((x) => x.toJson())),
      };
}

class MSXSmallAssetToJuItemModel {
  int currencyId;

  // 币种
  String currency;

  // 可用数量
  String availableAmount;

  // 折JU数量
  String convertJUAmount;

  MSXSmallAssetToJuItemModel({
    required this.currencyId,
    required this.currency,
    required this.availableAmount,
    required this.convertJUAmount,
  });

  factory MSXSmallAssetToJuItemModel.fromJson(Map<String, dynamic> json) =>
      MSXSmallAssetToJuItemModel(
        currencyId: json["currencyId"],
        currency: json["currency"]?.toUpperCase() ?? '',
        availableAmount: json["availableAmount"] ?? '0',
        convertJUAmount: json["convertJUAmount"] ?? '0',
      );

  toJson() => {
        "currencyId": currencyId,
        "currency": currency,
        "availableAmount": availableAmount,
        "convertJUAmount": convertJUAmount,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MSXSmallAssetToJuItemModel &&
          runtimeType == other.runtimeType &&
          currencyId == other.currencyId;

  @override
  int get hashCode => currencyId.hashCode;
}

/// 小额资产兑换记录数据模型
class MSXSmallAssetToJuExchangeRecord {
  final String currency;
  final String amount;
  // 兑换币种
  final String swapCurrency;
  final String swapAmount;
  final String fee;
  final int createTime;
  // 状态
  // 3兑换成功 （目前只展示成功的）
  final int orderStatus;

  MSXSmallAssetToJuExchangeRecord({
    required this.currency,
    required this.amount,
    required this.swapCurrency,
    required this.swapAmount,
    required this.fee,
    required this.createTime,
    required this.orderStatus,
  });

  factory MSXSmallAssetToJuExchangeRecord.fromJson(Map<String, dynamic> json) =>
      MSXSmallAssetToJuExchangeRecord(
        currency: json["currency"]?.toUpperCase() ?? '',
        amount: json["amount"],
        swapCurrency: json["swapCurrency"]?.toUpperCase() ?? 'JU',
        swapAmount: json["swapAmount"],
        fee: json["fee"],
        createTime: json["createTime"],
        orderStatus: json["orderStatus"],
      );
}
