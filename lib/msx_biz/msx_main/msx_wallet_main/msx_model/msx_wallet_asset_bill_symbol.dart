
class MSXWalletAssetBillSymbol {
  String? symbol;
  String? symbolAddress;

  MSXWalletAssetBillSymbol({this.symbol, this.symbolAddress});

  MSXWalletAssetBillSymbol.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    symbolAddress = json['symbolAddress'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['symbolAddress'] = symbolAddress;
    return data;
  }
}
