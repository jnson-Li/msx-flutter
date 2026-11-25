class MSXMarginSymbolModel {
  int? symbolId;
  String? symbol;
  int? buyCurrencyId;
  String? buyCurrency;
  int? sellCurrencyId;
  String? sellCurrency;
  String? maxLoanAmountBuy;
  String? maxLoanAmountSell;
  int? maxLeverage;
  String? dailyInterestRate;
  String? liquidationRate;
  String? tipsRate;

  MSXMarginSymbolModel(
      {this.symbolId,
      this.symbol,
      this.buyCurrencyId,
      this.buyCurrency,
      this.sellCurrencyId,
      this.sellCurrency,
      this.maxLoanAmountBuy,
      this.maxLoanAmountSell,
      this.maxLeverage,
      this.dailyInterestRate,
      this.liquidationRate,
      this.tipsRate});

  MSXMarginSymbolModel.fromJson(Map<String, dynamic> json)
      : this(
          symbolId: json['symbolId'],
          symbol: json['symbol'],
          buyCurrencyId: json['buyCurrencyId'],
          buyCurrency: json['buyCurrency'],
          sellCurrencyId: json['sellCurrencyId'],
          sellCurrency: json['sellCurrency'],
          maxLoanAmountBuy: json['maxLoanAmountBuy'],
          maxLoanAmountSell: json['maxLoanAmountSell'],
          maxLeverage: json['maxLeverage'],
          dailyInterestRate: json['dailyInterestRate'],
          liquidationRate: json['liquidationRate'],
          tipsRate: json['tipsRate'],
        );
}
