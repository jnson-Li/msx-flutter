import 'package:msx/msx_common/msx_common_export.dart';

class MSXStockAsset {
  String? currency;
  int? currencyId;
  String? frozenAmount;
  String? availableAmount;
  String? totalAmount;
  String? convertBtcAmount;
  String? convertUsdtAmount;
  String? freeze;
  String? stakeFrozenNum;
  String? transferAmount;


  ///锁仓
  String? trade;

  String? marketValue;
  String? costPrice;
  String? profitLossAmount;
  String? profitLossRatio;
  String? market; // US:美股 HK:港股
  int? isQuote; // 是否可作计价货币 1：是  0：否
  int? isStake; // 是否可质押 1：是  0：否

  MSXStockAsset(
      {this.currency,
        this.currencyId,
        this.frozenAmount,
        this.availableAmount,
        this.totalAmount,
        this.convertBtcAmount,
        this.convertUsdtAmount,
        this.freeze,
        this.trade,
        this.marketValue,
        this.costPrice,
        this.profitLossAmount,
        this.profitLossRatio,
        this.market,
        this.isQuote,
        this.isStake,
        this.stakeFrozenNum,
        this.transferAmount
      });

  MSXStockAsset.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    currencyId = json['currencyId'];
    frozenAmount = json['frozenAmount'];
    availableAmount = json['availableAmount'];
    totalAmount = json['totalAmount'];
    convertBtcAmount = json['convertBtcAmount'];
    convertUsdtAmount = json['convertUsdtAmount'];
    freeze = json['freeze'];
    trade = json['trade'];
    marketValue = json['marketValue'];
    costPrice = json['costPrice'];
    profitLossAmount = json['profitLossAmount'];
    profitLossRatio = json['profitLossRatio'];
    market = json['market'];
    isQuote = json['isQuote'];
    isStake = json['isStake'];
    stakeFrozenNum = json['stakeFrozenNum'];
    transferAmount = json['transferAmount'];
  }

  // get baseCurrency => null;

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['frozenAmount'] = frozenAmount;
    data['availableAmount'] = availableAmount;
    data['totalAmount'] = totalAmount;
    data['convertBtcAmount'] = convertBtcAmount;
    data['convertUsdtAmount'] = convertUsdtAmount;
    data['freeze'] = freeze;
    data['trade'] = trade;
    data['marketValue'] = marketValue;
    data['costPrice'] = costPrice;
    data['profitLossAmount'] = profitLossAmount;
    data['profitLossRatio'] = profitLossRatio;
    data['market'] = market;
    data['isQuote'] = isQuote;
    data['isStake'] = isStake;
    data['stakeFrozenNum'] = stakeFrozenNum;
    data['transferAmount'] = transferAmount;
    return data;
  }
}

class MSXWalletStockViewModel {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  List<MSXStockAsset>? assets;

  MSXWalletStockViewModel({this.totalUsdtAmount, this.totalBtcAmount, this.assets});

  MSXWalletStockViewModel.fromJson(Map<String, dynamic> json) {
    totalUsdtAmount = json['totalUsdtAmount'];
    totalBtcAmount = json['totalBtcAmount'];
    if (json['assets'] != null) {
      assets = <MSXStockAsset>[];
      json['assets'].forEach((v) {
        assets!.add(MSXStockAsset.fromJson(v));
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

