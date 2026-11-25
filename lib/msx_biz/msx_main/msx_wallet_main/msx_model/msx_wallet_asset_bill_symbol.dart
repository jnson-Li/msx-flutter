
class MSXWalletAssetBillSymbol {
  String? symbol;
  String? symbolAddress;

  MSXWalletAssetBillSymbol({this.symbol, this.symbolAddress});

  MSXWalletAssetBillSymbol.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    symbolAddress = json['symbolAddress'];
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'symbolAddress': symbolAddress,
      };
}
