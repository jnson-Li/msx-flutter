class MSXWalletLeverCoinModel {
  //币种id
  String? coinId;
  //币种名称
  String? coinName;
  //市场估值
  String? symbolQuota;
  //市场估值折合
  String? symbolConvertQuota;
  //卖方币种
  String? coinSellName;
  //卖方币种Id
  String? coinSellId;
  //卖方可用额度
  String? coinSellAvailableQuota;
  //卖方冻结额度
  String? coinSellFreezeQuota;
  //卖方可借额度
  String? coinSellBorrowQuota;
  //卖方币精度
  int? coinSellPrecision;
  //买方币种
  String? coinBuyName;
  //买方币种id
  String? coinBuyId;
  //买方可用额度
  String? coinBuyAvailableQuota;
  //买方冻结额度
  String? coinBuyFreezeQuota;
  //买方可借额度
  String? coinBuyBorrowQuota;
  //买方币精度
  int? coinBuyPrecision;

  ///BTC净资产
  String? btcNetAmount;

  ///BTC借贷资产
  String? btcLoanAmount;
  MSXWalletLeverCoinModel();
}
