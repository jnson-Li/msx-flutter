///杠杆的资产市场
class MSXMarginMarketAmountBean {
  MSXMarginCurrencyBean? base;
  MSXMarginCurrencyBean? quote;
  String? symbol;
  String? btcNetAmount;

  MSXMarginMarketAmountBean(
      {this.base, this.quote, this.symbol, this.btcNetAmount});

  MSXMarginMarketAmountBean.fromJson(Map<String, dynamic> json) {
    base = json['base'] != null
        ? MSXMarginCurrencyBean?.fromJson(json['base'])
        : null;
    quote = json['quote'] != null
        ? MSXMarginCurrencyBean?.fromJson(
          json['quote'],
        )
        : null;
    symbol = json['symbol'];
    btcNetAmount = json['btcNetAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['base'] = base!.toJson();
    data['quote'] = quote!.toJson();
    data['symbol'] = symbol;
    data['btcNetAmount'] = btcNetAmount;
    return data;
  }
}

//杠杆的资产市场数据bean类
class MSXMarginCurrencyBean {
  String? availableAmount; //可用
  String? currency; //币种
  int? currencyId; //币种id
  String? frozenAmount; //冻结
  String? loanAmount; //借款数量
  String? totalAmount; //总数量
  String? interestAmount; //利息
  String? capitalAmount; //本金数量

  int? accuracy; //精度
  String? coinLogo; //币种图标
  String? coinFullName; //币种全称

  int? coinPrecision; //币种精度

  String? convertAmount; //折合价

  MSXMarginCurrencyBean(
      {this.availableAmount,
      this.currency,
      this.currencyId,
      this.frozenAmount,
      this.loanAmount,
      this.totalAmount,
      this.interestAmount,
      this.capitalAmount,
      this.accuracy,
      this.coinLogo,
      this.coinFullName,
      this.coinPrecision,
      this.convertAmount});

  MSXMarginCurrencyBean.fromJson(Map<String, dynamic> json) {
    availableAmount = json['availableAmount'];
    currencyId = json['currencyId'];
    currency = json['currency'];
    frozenAmount = json['frozenAmount'];
    loanAmount = json['loanAmount'];
    totalAmount = json['totalAmount'];
    interestAmount = json['interestAmount'];
    capitalAmount = json['capitalAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['availableAmount'] = availableAmount;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['frozenAmount'] = frozenAmount;
    data['loanAmount'] = loanAmount;
    data['totalAmount'] = totalAmount;
    data['interestAmount'] = interestAmount;
    data['capitalAmount'] = capitalAmount;
    return data;
  }
}