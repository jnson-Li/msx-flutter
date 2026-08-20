/// 交易类型枚举
enum MSXPayTransactionType {
  scanPayment, // 1 - 扫码付款
  scanReceive, // 2 - 扫码收款
  transfer, // 3 - 转账
  deposit, // 4 - 充值
  financeBuy, // 5 - 理财申购
  financeSell, // 6 - 理财赎回
  fiatBuyCrypto, //7 法币入金
  fiatSellCrypto, //7 法币入金

}

/// 扩展：每个枚举返回其对应的 int 值
extension MSXPayTransactionTypeExtension on MSXPayTransactionType {
  int get value {
    switch (this) {
      case MSXPayTransactionType.scanPayment:
        return 1;
      case MSXPayTransactionType.scanReceive:
        return 2;
      case MSXPayTransactionType.transfer:
        return 3;
      case MSXPayTransactionType.deposit:
        return 4;
      case MSXPayTransactionType.financeBuy:
        return 5;
      case MSXPayTransactionType.financeSell:
        return 6;
      case MSXPayTransactionType.fiatBuyCrypto:
        return 7;
      case MSXPayTransactionType.fiatSellCrypto:
        return 8;
    }
  }
}
