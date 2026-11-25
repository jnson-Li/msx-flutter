class MSXWalletOnchainListModel {

  String? symbol;
  String? name;
  String? totalAmount;
  String? balance;
  String? frozenAmount;
  String? imageUrl;
  String? usdtAmount;


  MSXWalletOnchainListModel({this.symbol, this.name, this.totalAmount, this.balance, this.frozenAmount, this.imageUrl, this.usdtAmount});

  MSXWalletOnchainListModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    name = json['name'];
    totalAmount = json['totalAmount'];
    balance = json['balance'];
    frozenAmount = json['frozenAmount'];
    imageUrl = json['imageUrl'];
    usdtAmount = json['usdtAmount'];
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'name': name,
        'totalAmount': totalAmount,
        'balance': balance,
        'frozenAmount': frozenAmount,
        'imageUrl': imageUrl,
        'usdtAmount': usdtAmount,
      };
}
