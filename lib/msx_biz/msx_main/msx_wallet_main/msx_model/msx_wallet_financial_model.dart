// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_order_list_modal.dart';

class MSXAsset {
  String? currency;
  int? currencyId;
  String? frozenAmount;
  String? availableAmount;
  String? totalAmount;

  MSXAsset({
    this.currency,
    this.currencyId,
    this.frozenAmount,
    this.availableAmount,
    this.totalAmount,
  });

  MSXAsset.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    currencyId = json['currencyId'];
    frozenAmount = json['frozenAmount'];
    availableAmount = json['availableAmount'];
    totalAmount = json['totalAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['frozenAmount'] = frozenAmount;
    data['availableAmount'] = availableAmount;
    data['totalAmount'] = totalAmount;
    return data;
  }
}

class MSXWalletFinancialCoinViewModel {
  String? totalBtcNetAmount;
  String? totalBtcAmount;
  List<MSXAsset?>? assets;

  MSXWalletFinancialCoinViewModel({this.totalBtcNetAmount, this.totalBtcAmount, this.assets});

  MSXWalletFinancialCoinViewModel.fromJson(Map<String, dynamic> json) {
    totalBtcNetAmount = json['totalBtcNetAmount'];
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
    data['totalBtcNetAmount'] = totalBtcNetAmount;
    data['totalBtcAmount'] = totalBtcAmount;
    data['assets'] = assets?.map((v) => v?.toJson()).toList();
    return data;
  }
}

class MSXWalletFinancialProductViewModel {
  String? lastInterestAmount;
  String? lastInterestAmountBtc;

  String? totalAssets;
  String? totalAssetsBtc;

  String? totalInterestAmount;
  String? totalInterestAmountBtc;

  MSXWalletFinancialProductViewModel({this.lastInterestAmount, this.totalAssets, this.totalInterestAmount});

  MSXWalletFinancialProductViewModel.fromJson(Map<String, dynamic> json) {
    lastInterestAmount = json['lastInterestAmount'];
    lastInterestAmountBtc = json['lastInterestAmountBtc'];

    totalAssets = json['totalAssets'];
    totalAssetsBtc = json['totalAssetsBtc'];

    totalInterestAmount = json['totalInterestAmount'];
    totalInterestAmountBtc = json['totalInterestAmountBtc'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['lastInterestAmount'] = lastInterestAmount;
    data['totalAssets'] = totalAssets;
    data['totalInterestAmount'] = totalInterestAmount;
    return data;
  }
}

class MSXFinanceCoinItem {
  String? currency;
  String? amount;
  String? coverAmount;
  List<MSXFinanceCoinChildProduct>? products;

  MSXFinanceCoinItem({
    this.currency,
    this.amount,
    this.coverAmount,
    this.products,
  });

  MSXFinanceCoinItem.fromResp(MSXFinancialPositionCurrencyResp resp) {
    amount = resp.amount ?? "0";
    currency = resp.currency ?? "";
    products = resp.positionList
            ?.map((e) => MSXFinanceCoinChildProduct(
                  productName: e.productName,
                  interestCurrency: e.interestCurrency,
                  poolReward: e.poolReward?.toDouble(),
                  subscribed: double.tryParse(e.subscribed ?? "0")?.toDouble(),
                  duration: e.duration?.toInt(),
                  positionId: e.positionId ?? "",
                  amount: e.amount ?? "0",
                  category: MSXJCFinanceCategoryType.fromValue(e.category),
                  productType: MSXJCFinanceProductType.fromValue(e.productType),
                  referenceAnnualIncome: MSXApy.apyListToStringShow(e.apyList ?? []),
                  systemTag: e.systemTag,
                  currencyPrecision: e.currencyPrecision,
                  totalProfit: e.accInterest ?? "",
                  baseApy: e.baseApy,
                  maxApy: e.maxApy,
                  maxPrice: e.maxPrice,
                  minApy: e.minApy,
                  minPrice: e.minPrice,
                  optionSide: e.optionSide,
                  target: e.target,
                  interestCurrencies: e.interestCurrencies,
                  currency: e.currency ?? currency,
                  isMultiInterest: e.isMultiInterest,
                  profitYesterdayMulti: e.profitYesterdayMulti,
                  totalProfitMulti: e.totalProfitMulti,
                  increaseRate: e.increaseRate,
                  totalReward: e.totalReward,
                  rewardPercent: e.rewardPercent,
                  issuePrice: e.issuePrice,
                  totalQuota: e.totalQuota,
                ))
            .toList() ??
        [];
  }

  //计算折合价格
  static getAmountCover(String showCoin, List<MSXFinanceCoinItem> items, MSXSpotApiRepository spotApiRepository) {
    for (var element in items) {
      final cover =
          spotApiRepository.calculatePricingCurrency(element.currency?.toLowerCase() ?? "", element.amount ?? "0");
      element.coverAmount = "$showCoin$cover";
    }
    return items;
  }
}

class MSXFinanceCoinChildProduct {
  String? amount;
  MSXJCFinanceCategoryType? category;
  MSXJCFinanceProductType? productType;
  String? referenceAnnualIncome;
  String? totalProfit;
  String? positionId;
  String? currency;
  String? interestCurrency;
  String? productName;
  double? subscribed; // 池子可申购总量
  double? poolReward; //池子总收益
  int? duration; // 持仓时间 单位 天
  String? systemTag; //系统标签
  num? currencyPrecision; // 申购币种精度，位数
  ///基础年化
  num? baseApy;

  ///高收益区间最大年化
  num? maxApy;

  ///高收益区间最大价格
  num? maxPrice;

  ///高收益区间最小年化
  num? minApy;

  ///高收益区间最小价格
  num? minPrice;

  ///方向
  String? optionSide;

  ///标的币种
  String? target;

  // 收益币种
  List<MSXJCInterestCurrency?>? interestCurrencies;

  // 是否为多种收益币种
  bool? isMultiInterest;

  // 昨日收益
  List<MSXJCInterestCurrency?>? profitYesterdayMulti;

  // 累计收益
  List<MSXJCInterestCurrency?>? totalProfitMulti;

  // 返佣收益
  String? increaseRate;

  // launchpool 年化收益增加字段
  String? totalReward;
  String? rewardPercent;
  String? issuePrice;
  String? totalQuota;

  MSXFinanceCoinChildProduct({
    this.amount,
    this.category,
    this.productType,
    this.referenceAnnualIncome,
    this.totalProfit,
    this.positionId,
    this.interestCurrency,
    this.productName,
    this.subscribed,
    this.poolReward,
    this.duration,
    this.systemTag,
    this.currencyPrecision,
    this.baseApy,
    this.maxApy,
    this.maxPrice,
    this.minApy,
    this.minPrice,
    this.optionSide,
    this.target,
    this.currency,
    this.interestCurrencies,
    this.isMultiInterest,
    this.profitYesterdayMulti,
    this.totalProfitMulti,
    this.increaseRate,
    this.totalReward,
    this.rewardPercent,
    this.issuePrice,
    this.totalQuota,
  });

  MSXJCFinancialProductsItem convertToJCFinancialProductsItem() {
    return MSXJCFinancialProductsItem(
      totalReward: this.totalReward,
      rewardPercent: this.rewardPercent,
      issuePrice: this.issuePrice,
      totalQuota: this.totalQuota,
      productType: this.productType?.value ,
      currency: this.currency,
      interestCurrency: this.interestCurrency,
      duration: this.duration,
      subscribed: this.subscribed.toString(),
    );
  }
}

class MSXFinanceProductItem {
  MSXJCFinanceCategoryType? category;
  MSXJCFinanceProductType? productType;
  String? amount;
  String? coverAmount;
  List<MSXFinanceProductChildProduct>? products;

  MSXFinanceProductItem({
    this.category,
    this.productType,
    required this.amount,
    required this.products,
  });

  MSXFinanceProductItem.fromResp(MSXFinancialPositionProductResp resp) {
    amount = resp.amount ?? "0";
    category = MSXJCFinanceCategoryType.fromValue(resp.category);
    productType = MSXJCFinanceProductType.fromValue(resp.productType);
    products = resp.positionList
            ?.map((e) => MSXFinanceProductChildProduct(
                  subscribed: double.tryParse(e.subscribed ?? "0") ?? 0,
                  poolReward: e.poolReward?.toDouble() ?? 0,
                  duration: e.duration?.toInt() ?? 0,
                  productName: e.productName ?? "",
                  interestCurrency: e.interestCurrency ?? "",
                  positionId: e.positionId ?? "",
                  amount: e.amount ?? "0",
                  currency: e.currency ?? "",
                  referenceAnnualIncome: MSXApy.apyListToStringShow(e.apyList ?? []),
                  totalProfit: e.accInterest ?? "",
                  category: MSXJCFinanceCategoryType.fromValue(e.category),
                  productType: MSXJCFinanceProductType.fromValue(e.productType),
                  systemTag: e.systemTag,
                  currencyPrecision: e.currencyPrecision,
                  baseApy: e.baseApy,
                  maxApy: e.maxApy,
                  maxPrice: e.maxPrice,
                  minApy: e.minApy,
                  minPrice: e.minPrice,
                  optionSide: e.optionSide,
                  target: e.target,
                  interestCurrencies: e.interestCurrencies,
                  isMultiInterest: e.isMultiInterest,
                  profitYesterdayMulti: e.profitYesterdayMulti,
                  totalProfitMulti: e.totalProfitMulti,
                  increaseRate: e.increaseRate,
                  totalReward: e.totalReward,
                  rewardPercent: e.rewardPercent,
                  issuePrice: e.issuePrice,
                  totalQuota: e.totalQuota,
                ))
            .toList() ??
        [];
  }

  //计算折合价格
  static getAmountCover(String showCoin, List<MSXFinanceProductItem> items, MSXSpotApiRepository spotApiRepository) {
    int index = 0;
    while (index < items.length) {
      final element = items[index];
      final cover = spotApiRepository.calculatePricingCurrency("usdt", element.amount ?? "0");
      element.coverAmount = "$showCoin$cover";
      index++;
    }
    return items;
  }
}

class MSXFinanceProductChildProduct {
  String amount;
  String referenceAnnualIncome;
  String totalProfit;
  String currency;
  String positionId;
  String interestCurrency;
  String productName;
  double subscribed; // 池子可申购总量
  double poolReward; //池子总收益
  int duration; // 持仓时间 单位 天
  MSXJCFinanceCategoryType? category;
  MSXJCFinanceProductType? productType;
  String? systemTag;
  num? currencyPrecision; // 申购币种精度，位数
  ///基础年化
  num? baseApy;

  ///高收益区间最大年化
  num? maxApy;

  ///高收益区间最大价格
  num? maxPrice;

  ///高收益区间最小年化
  num? minApy;

  ///高收益区间最小价格
  num? minPrice;

  ///方向
  String? optionSide;

  ///标的币种
  String? target;

  // 收益币种
  List<MSXJCInterestCurrency?>? interestCurrencies;

  // 是否为多种收益币种
  bool? isMultiInterest;

  // 昨日收益
  List<MSXJCInterestCurrency?>? profitYesterdayMulti;

  // 累计收益
  List<MSXJCInterestCurrency?>? totalProfitMulti;

  // 返佣收益
  String? increaseRate;

  // launchpool 年化收益增加字段
  String? totalReward;
  String? rewardPercent;
  String? issuePrice;
  String? totalQuota;

  MSXFinanceProductChildProduct({
    required this.amount,
    required this.referenceAnnualIncome,
    required this.totalProfit,
    required this.currency,
    required this.positionId,
    required this.interestCurrency,
    required this.productName,
    required this.subscribed,
    required this.poolReward,
    required this.duration,
    required this.category,
    required this.productType,
    required this.systemTag,
    required this.currencyPrecision,
    this.baseApy,
    this.maxApy,
    this.maxPrice,
    this.minApy,
    this.minPrice,
    this.optionSide,
    this.target,
    this.interestCurrencies,
    this.isMultiInterest,
    this.profitYesterdayMulti,
    this.totalProfitMulti,
    this.increaseRate,
    this.totalReward,
    this.rewardPercent,
    this.issuePrice,
    this.totalQuota,
  });

  MSXJCFinancialProductsItem convertToJCFinancialProductsItem() {
    return MSXJCFinancialProductsItem(
      totalReward: this.totalReward,
      rewardPercent: this.rewardPercent,
      issuePrice: this.issuePrice,
      totalQuota: this.totalQuota,
      productType: this.productType?.value,
      currency: this.currency,
      interestCurrency: this.interestCurrency,
      duration: this.duration,
      subscribed: this.subscribed.toString(),
    );
  }
}
