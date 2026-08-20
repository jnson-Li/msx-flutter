/// 预创建订单model
class MSXOnChainCalcOrderModel {
  /// 订单金额
  String? orderAmount;

  /// USDT价值
  String? valueInUsdt;

  /// Token数量
  String? tokenQuantity;

  /// 交易费用 = 服务费 + 链上交易费
  String? tradingFee;

  /// 买入订单总金额
  String? orderTotalAmount;

  /// 卖出预估收入
  String? estimateAmount;

  MSXOnChainCalcOrderModel(
      {this.orderAmount,
      this.valueInUsdt,
      this.tokenQuantity,
      this.tradingFee,
      this.orderTotalAmount,
      this.estimateAmount});

  MSXOnChainCalcOrderModel.fromJson(Map<String, dynamic> json) {
    orderAmount = json['orderAmount'];
    valueInUsdt = json['valueInUsdt'];
    tokenQuantity = json['tokenQuantity'];
    tradingFee = json['tradingFee'];
    orderTotalAmount = json['orderTotalAmount'];
    estimateAmount = json['estimateAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['orderAmount'] = this.orderAmount;
    data['valueInUsdt'] = this.valueInUsdt;
    data['tokenQuantity'] = this.tokenQuantity;
    data['tradingFee'] = this.tradingFee;
    data['orderTotalAmount'] = this.orderTotalAmount;
    data['estimateAmount'] = this.estimateAmount;
    return data;
  }
}
