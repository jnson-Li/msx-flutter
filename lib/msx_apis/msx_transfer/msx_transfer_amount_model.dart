import 'package:msx/msx_common/msx_dateformat.dart';

class MSXSpotSingleAmountModel {
  //可用数量
  String? availableAmount;

  //折算BTC数量
  String? convertBtcAmount;

  //币种
  String? currency;

  //币种Id
  int? currencyId;

  //冻结
  String? frozenAmount;

  //总数量
  String? totalAmount;

  MSXSpotSingleAmountModel(
      {this.availableAmount,
      this.convertBtcAmount,
      this.currency,
      this.currencyId,
      this.frozenAmount,
      this.totalAmount});

  MSXSpotSingleAmountModel.fromJson(Map<String, dynamic> json) {
    availableAmount = json['availableAmount'];
    convertBtcAmount = json['convertBtcAmount'];
    currency = json['currency'];
    currencyId = json['currencyId'];
    frozenAmount = json['frozenAmount'];
    totalAmount = json['totalAmount'];
  }
}

class MSXUSDTFuturesSingleAmountModel {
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

  MSXUSDTFuturesSingleAmountModel(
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

  MSXUSDTFuturesSingleAmountModel.fromJson(Map<String, dynamic> json) {
    symbolId = json['symbolId'];
    symbol = json['symbol'];
    buyCurrencyId = json['buyCurrencyId'];
    buyCurrency = json['buyCurrency'];
    sellCurrencyId = json['sellCurrencyId'];
    sellCurrency = json['sellCurrency'];
    maxLoanAmountBuy = json['maxLoanAmountBuy'];
    maxLoanAmountSell = json['maxLoanAmountSell'];
    maxLeverage = json['maxLeverage'];
    dailyInterestRate = json['dailyInterestRate'];
    liquidationRate = json['liquidationRate'];
    tipsRate = json['tipsRate'];
  }
}

class MSXCoinFuturesSingleAmountModel {}

class MSXMarginSingleAmountModel {}

/// 划转账户合并币种列表
class MSXTransferAccountCurrencyModel {
  MSXTransferAccountCurrencyModel({
    required this.currency,
    required this.availableAmount,
    required this.convertAmount,
  });

  String currency;
  String availableAmount;
  String convertAmount;

  double convertedAmountAsDouble() {
    return convertAmount.reverseFormat() ?? 0;
  }
}

/// 划转请求上传bean
class MSXTransferReq {
  MSXTransferReq({
    required this.bizId,
    required this.from,
    required this.to,
    required this.currency,
    required this.symbol,
    required this.amount,
  });

  //业务ID:接口不做要求，默认传当前时间戳
  String bizId;

  //划出业务账户
  String from;

  //划入业务账户
  String to;

  //划转币种
  String currency;

  //杠杆交易对,杠杆划转需要
  String? symbol;

  //划转的数量
  String amount;
}

/// 划转选择币种页面列表
class MSXTransferSelectCurrencyModel {
  MSXTransferSelectCurrencyModel({
    required this.currency,
    required this.currencyLogo,
    required this.currencyFullName,
    required this.availableAmount,
    required this.convertAmount,
    required this.maxPrecision,
  });

  String? currency;
  String? currencyLogo;
  String? currencyFullName;
  String? availableAmount;
  String? convertAmount;
  int? maxPrecision;

  double convertedAmountAsDouble(String? convertAmount) {
    return convertAmount?.reverseFormat() ?? 0;
  }
}
