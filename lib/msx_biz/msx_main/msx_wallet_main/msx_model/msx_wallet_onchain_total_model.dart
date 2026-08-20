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

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['totalAmount'] = totalAmount;
    data['valueInBtc'] = valueInBtc;
    data['valueInUsd'] = valueInUsd;
    return data;
  }
}
