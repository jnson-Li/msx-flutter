//跳转单币种页面需要传的参数
class MSXSafetyCoinModel{
  final String? currencyId;
  final String icon;
  final String symbol;
  final String? contract;
  final String? amount;
  final String? usdtPrice;

  MSXSafetyCoinModel({
    this.currencyId,
    required this.icon,
    required this.symbol,
    this.contract,
    this.amount,
    this.usdtPrice,
});
}