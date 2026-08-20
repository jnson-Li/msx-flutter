class MSXJCFuturesTradeInfo {
  /// 手续费
  String? fee;

  /// 手续费币种
  String? feeCoin;

  /// 订单id
  String? orderId;

  /// 成交价格
  String? price;

  /// 成交数量
  String? quantity;

  /// 交易对
  String? symbol;

  /// 时间
  int? timestamp;

  ///
  String? takerMaker;

  /// 抵扣金金额
  String? couponDeductFee;

  /// 体验金金额
  String? bonusDeductFee;

  MSXJCFuturesTradeInfo.fromJson(Map<String, dynamic> json) {
    fee = json['fee'];
    feeCoin = json['feeCoin'];
    orderId = json['orderId'];
    price = json['price'];
    quantity = json['quantity'];
    symbol = json['symbol'];
    timestamp = json['timestamp'];
    takerMaker = json['takerMaker'];
    couponDeductFee = json['couponDeductFee'];
    bonusDeductFee = json['bonusDeductFee'];
  }
}
