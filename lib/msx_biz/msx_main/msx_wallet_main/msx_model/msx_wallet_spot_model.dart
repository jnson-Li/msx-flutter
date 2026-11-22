import 'package:decimal/decimal.dart';

class MSXAsset {
  String? currency;
  int? currencyId;
  String? frozenAmount;
  String? availableAmount;
  String? totalAmount;
  String? convertBtcAmount;
  String? convertUsdtAmount;
  String? freeze;

  /// 持仓成本与浮动盈亏保持接口精度，缺失时不补零。
  String? costPrice;
  String? profit;

  ///冻结
  String? copyTrade;

  /// 服务端单列的旧跟单冻结金额合并到现货资产的其他冻结。
  Decimal get otherFrozenAmount =>
      (Decimal.tryParse(freeze ?? '') ?? Decimal.zero) +
      (Decimal.tryParse(copyTrade ?? '') ?? Decimal.zero);

  String? lock;

  ///锁仓
  String? trade;

  ///委托冻结
  String? withdraw;

  ///提现冻结

  MSXAsset(
      {this.costPrice,
      this.profit,
      this.currency,
      this.currencyId,
      this.frozenAmount,
      this.availableAmount,
      this.totalAmount,
      this.convertBtcAmount,
      this.convertUsdtAmount,
      this.freeze,
      this.copyTrade,
      this.lock,
      this.trade,
      this.withdraw});

  MSXAsset.fromJson(Map<String, dynamic> json) {
    costPrice = json['costPrice']?.toString();
    profit = json['profit']?.toString();
    currency = json['currency'];
    currencyId = json['currencyId'];
    frozenAmount = json['frozenAmount'];
    availableAmount = json['availableAmount'];
    totalAmount = json['totalAmount'];
    convertBtcAmount = json['convertBtcAmount'];
    convertUsdtAmount = json['convertUsdtAmount'];
    freeze = json['freeze'];
    copyTrade = json['copyTrade'];
    lock = json['lock'];
    trade = json['trade'];
    withdraw = json['withdraw'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (costPrice != null) data['costPrice'] = costPrice;
    if (profit != null) data['profit'] = profit;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['frozenAmount'] = frozenAmount;
    data['availableAmount'] = availableAmount;
    data['totalAmount'] = totalAmount;
    data['convertBtcAmount'] = convertBtcAmount;
    data['convertUsdtAmount'] = convertUsdtAmount;
    data['freeze'] = freeze;
    data['copyTrade'] = copyTrade;
    data['lock'] = lock;
    data['trade'] = trade;
    data['withdraw'] = withdraw;
    return data;
  }
}

class MSXWalletSpotViewModel {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  List<MSXAsset?>? assets;

  MSXWalletSpotViewModel({this.totalUsdtAmount, this.totalBtcAmount, this.assets});

  MSXWalletSpotViewModel.fromJson(Map<String, dynamic> json) {
    totalUsdtAmount = json['totalUsdtAmount'];
    totalBtcAmount = json['totalBtcAmount'];
    if (json['assets'] != null) {
      assets = <MSXAsset>[];
      json['assets'].forEach((v) {
        assets!.add(MSXAsset.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['totalUsdtAmount'] = totalUsdtAmount;
    data['totalBtcAmount'] = totalBtcAmount;
    data['assets'] = assets?.map((v) => v?.toJson()).toList();
    return data;
  }
}
