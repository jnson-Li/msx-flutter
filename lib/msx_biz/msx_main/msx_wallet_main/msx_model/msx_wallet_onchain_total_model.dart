class MSXWalletOnChainTotalModel {
  String? totalAmount;
  String? valueInBtc;
  String? valueInUsd;

  MSXWalletOnChainTotalModel({this.totalAmount, this.valueInBtc, this.valueInUsd});

  MSXWalletOnChainTotalModel.fromJson(Map<String, dynamic> json) {
    totalAmount = json['totalAmount'];
    valueInBtc = json['valueInBtc'];
    valueInUsd = json['valueInUsd'];
  }

  Map<String, dynamic> toJson() => {
        'totalAmount': totalAmount,
        'valueInBtc': valueInBtc,
        'valueInUsd': valueInUsd,
      };
}
