/// 收款二维码模型
class MSXPayTransferByModel {
  ///收款对象索引方式 1:邮箱,2:手机号,3:UID
  int recipientType;
  ///转账数币
  final String crypto;
  ///转账数量
  final String amount;
  ///转换汇率
  final String convertAmount;

  void setRecipientType(int recipientType){
    this.recipientType=recipientType;
  }
  MSXPayTransferByModel(this.recipientType, this.crypto, this.amount,this.convertAmount);

}
