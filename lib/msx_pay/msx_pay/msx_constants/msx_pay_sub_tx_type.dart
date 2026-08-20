class MSXPaySubTxType {
  const MSXPaySubTxType._();

  static const int scanPay = 101; // 扫码付款
  static const int scanReceive = 202; // 扫码收款

  static const int transferPay = 301; // 转账付款
  static const int transferReceive = 302; // 转账收款

  static const int rechargePay = 401; // 充值付款
  static const int rechargeReceive = 402; // 充值收款

  static const int financeBuyPay = 501; // 理财申购付款
  static const int financeBuyReceive = 501; // 理财申购收款

  static const int financeRedeemPay = 601; // 理财赎回付款
  static const int financeRedeemReceive = 602; // 理财赎回收款

  static const int depositPay = 701; // 入金付款
  static const int depositReceive = 702; // 入金收款

  static const int withdrawPay = 801; // 出金付款
  static const int withdrawReceive = 802; // 出金收款

  static const int qrPayPay = 901; // 扫码支付付款
  static const int qrPayReceive = 902; // 扫码支付收款

  static const int refundPay = 1101; // 退款付款
  static const int refundReceive = 1102; // 退款收款
}
