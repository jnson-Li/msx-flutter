class MSXWalletContractTotalModel {
  String? coin;
  String? convert;
  String? usdtConvert;

  MSXWalletContractTotalModel({this.coin, this.convert});

  MSXWalletContractTotalModel.fromJson(Map<String, dynamic> json) {
    coin = json['coin'];
    convert = json['convert'];
    usdtConvert = json['usdtConvert'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['coin'] = coin;
    data['convert'] = convert;
    data['usdtConvert'] = usdtConvert;
    return data;
  }
}
