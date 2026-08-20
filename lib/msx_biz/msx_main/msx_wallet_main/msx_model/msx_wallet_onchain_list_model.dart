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

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['name'] = name;
    data['totalAmount'] = totalAmount;
    data['balance'] = balance;
    data['frozenAmount'] = frozenAmount;
    data['imageUrl'] = imageUrl;
    data['usdtAmount'] = usdtAmount;
    return data;
  }
}
