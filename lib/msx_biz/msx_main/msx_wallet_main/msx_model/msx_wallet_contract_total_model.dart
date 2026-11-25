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

  Map<String, dynamic> toJson() => {
        'coin': coin,
        'convert': convert,
        'usdtConvert': usdtConvert,
      };
}
