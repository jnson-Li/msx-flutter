class MSXWalletContractCoinModel {
  //logo
  String? futuresLogo;
  //名称
  String? futuresName;
  //币种权重
  int? sort;
  //钱包余额
  String? balanceAmount;
  //未实现盈亏
  String? unrealizedProfitLossAmount;
  //账户权益
  String? accountEquityAmount;
  //可用保证金
  String? freeMarginAmount;
  //体验金
  String? bonus;
  //抵扣金
  String? coupon;
  String? totalAmount;
  //可用保证金,净资产余额
  String? amount;

  //折合金额
  String? convertBtcAmount;

  // 跟单子账号资产
  String? copyTradingBalance;

  //币种精度
  int? precision;

  MSXWalletContractCoinModel();
}

class MSXWalletContractModel {
  int? accountId;
  int? userId;
  String? coin;
  int? underlyingType;
  String? walletBalance;
  String? openOrderMarginFrozen;
  String? isolatedMargin;
  String? crossedMargin;
  String? amount;

  /// 划转可转数量。老版本后端没有返回该字段时为 null。
  String? transferBalance;
  String? totalAmount;
  String? profit;
  String? notProfit;
  String? bonus;
  String? coupon;
  String? convertUsdtAmount;
  String? convertBtcAmount;

  /// 跟单子账号余额
  String? copyTradingBalance;

  /// 跟单子账号折合USDT数量
  String? copyTradingBalanceConvertUsdtAmount;

  /// 跟单子账户折合BTC数量
  String? copyTradingBalanceConvertBtcAmount;

  /// 划转页展示和“全部”使用的可转数量。
  /// 优先取后端的 transferBalance；字段缺失或为空时退回 amount，兼容老版本后端。
  /// 字段存在时（包括 "0"）以它为准，不会被 amount 覆盖。
  String? get transferableAmount {
    final value = transferBalance;
    if (value == null || value.trim().isEmpty) {
      return amount;
    }
    return value;
  }

  MSXWalletContractModel(
      {this.accountId,
      this.userId,
      this.coin,
      this.underlyingType,
      this.walletBalance,
      this.openOrderMarginFrozen,
      this.isolatedMargin,
      this.crossedMargin,
      this.amount,
      this.transferBalance,
      this.totalAmount,
      this.profit,
      this.notProfit,
      this.bonus,
      this.coupon,
      this.convertUsdtAmount,
      this.convertBtcAmount,
      this.copyTradingBalance,
      this.copyTradingBalanceConvertUsdtAmount,
      this.copyTradingBalanceConvertBtcAmount});

  MSXWalletContractModel.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'];
    userId = json['userId'];
    coin = json['coin'];
    underlyingType = json['underlyingType'];
    walletBalance = json['walletBalance'];
    openOrderMarginFrozen = json['openOrderMarginFrozen'];
    isolatedMargin = json['isolatedMargin'];
    crossedMargin = json['crossedMargin'];
    amount = json['amount'];
    transferBalance = json['transferBalance'];
    totalAmount = json['totalAmount'];
    profit = json['profit'];
    notProfit = json['notProfit'];
    bonus = json['bonus'];
    coupon = json['coupon'];
    convertUsdtAmount = json['convertUsdtAmount'];
    convertBtcAmount = json['convertBtcAmount'];
    copyTradingBalance = json['copyTradingBalance'];
    copyTradingBalanceConvertUsdtAmount = json['copyTradingBalanceConvertUsdtAmount'];
    copyTradingBalanceConvertBtcAmount = json['copyTradingBalanceConvertBtcAmount'];
  }

  get symbol => null;

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['accountId'] = accountId;
    data['userId'] = userId;
    data['coin'] = coin;
    data['underlyingType'] = underlyingType;
    data['walletBalance'] = walletBalance;
    data['openOrderMarginFrozen'] = openOrderMarginFrozen;
    data['isolatedMargin'] = isolatedMargin;
    data['crossedMargin'] = crossedMargin;
    data['amount'] = amount;
    data['transferBalance'] = transferBalance;
    data['totalAmount'] = totalAmount;
    data['profit'] = profit;
    data['notProfit'] = notProfit;
    data['bonus'] = bonus;
    data['coupon'] = coupon;
    data['convertUsdtAmount'] = convertUsdtAmount;
    data['convertBtcAmount'] = convertBtcAmount;
    data['copyTradingBalance'] = copyTradingBalance;
    data['copyTradingBalanceConvertUsdtAmount'] = copyTradingBalanceConvertUsdtAmount;
    data['copyTradingBalanceConvertBtcAmount'] = copyTradingBalanceConvertBtcAmount;
    return data;
  }
}

/*
// Example Usage
Map<String, dynamic> map = jsonDecode(<myJSONString>);
var myRootNode = Root.fromJson(map);
*/

class MSXWalletContractAllCoinModel {
  List<String>? coinList;

  MSXWalletContractAllCoinModel({this.coinList});

  factory MSXWalletContractAllCoinModel.fromJson(Map<String, dynamic> json) {
    return MSXWalletContractAllCoinModel(
      coinList: json['coinList'].cast<String>(),
    );
  }
}

/// 合约体验金
class MSXFuturesTrialFund {
  String? bonus; // 体验金
  String? disRate; // 抵扣比例
  String? currency; // 币种
  int? expireTime; //失效时间

  MSXFuturesTrialFund({
    this.bonus,
    this.disRate,
    this.currency,
    this.expireTime,
  });

  MSXFuturesTrialFund.fromJson(Map<String, dynamic> json) {
    bonus = json['bonus'];
    disRate = json['disRate'];
    currency = json['currency'];
    expireTime = json['expireTime'];
  }
}
