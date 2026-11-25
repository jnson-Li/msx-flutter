class MSXSmallExchangeItem {
  String? amount;
  String? btcAmount;
  num? coinId;
  String? coinName;
  String? jcAmount;
  String? jcFee;
  bool? isConvert;
  bool selected = false;

  MSXSmallExchangeItem(
      {this.amount,
      this.btcAmount,
      this.coinId,
      this.coinName,
      this.isConvert,
      this.selected = false,
      this.jcAmount,
      this.jcFee});

  MSXSmallExchangeItem.fromJson(Map<String, dynamic> json) {
    amount = json['amount'];
    btcAmount = json['btcAmount'];
    coinId = json['coinId'];
    coinName = json['coinName'];
    isConvert = json['isConvert'];
    jcAmount = json['jcAmount'];
    jcFee = json['jcFee'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['amount'] = amount;
    data['coinId'] = coinId;
    data['coinName'] = coinName;
    return data;
  }
}

class MSXSmallExchange {
  List<MSXSmallExchangeItem>? coinParams;
  String? earnJcAmount;
  String? totalJcAmount;
  String? totalJcFee;

  MSXSmallExchange(
      {this.coinParams,
      this.earnJcAmount,
      this.totalJcAmount,
      this.totalJcFee});

  MSXSmallExchange.fromJson(Map<String, dynamic> json) {
    earnJcAmount = json['earnJcAmount'];
    totalJcAmount = json['totalJcAmount'];
    totalJcFee = json['totalJcFee'];
    if (json['coinParams'] != null) {
      coinParams = <MSXSmallExchangeItem>[];
      json['coinParams'].forEach((v) {
        coinParams!.add(MSXSmallExchangeItem.fromJson(v));
      },
      );
    }
  }
}
