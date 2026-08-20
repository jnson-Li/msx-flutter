
class MSXJCProductItem {
  String? category;
  String? productType;
  num? minApy;
  String? minApyStr;
  num? maxApy;
  String? maxApyStr;
  // 申购币种
  String? maxApyCurrency;
  int? maxApyCurrencyId;
  int? maxApyProductId;
  // 收益币种
  String? maxApyInterestCurrency;
  int? maxApyInterestCurrencyId;

  MSXJCProductItem({
    this.category,
    this.productType,
    this.minApy,
    this.minApyStr,
    this.maxApy,
    this.maxApyStr,
    this.maxApyCurrency,
    this.maxApyCurrencyId,
    this.maxApyProductId,
    this.maxApyInterestCurrency,
    this.maxApyInterestCurrencyId,
  });

  MSXJCProductItem.fromJson(Map<String, dynamic> json) {
    category = json['category'];
    productType = json['productType'];
    minApy = json['minApy'];
    minApyStr = json['minApyStr'];
    maxApy = json['maxApy'];
    maxApyStr = json['maxApyStr'];
    maxApyCurrency = json['maxApyCurrency'];
    maxApyCurrencyId = json['maxApyCurrencyId'];
    maxApyProductId = json['maxApyProductId'];
    maxApyInterestCurrency = json['maxApyInterestCurrency'];
    maxApyInterestCurrencyId = json['maxApyInterestCurrencyId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['category'] = category;
    data['productType'] = productType;
    data['minApy'] = minApy;
    data['minApyStr'] = minApyStr;
    data['maxApy'] = maxApy;
    data['maxApyStr'] = maxApyStr;
    data['maxApyCurrency'] = maxApyCurrency;
    data['maxApyCurrencyId'] = maxApyCurrencyId;
    data['maxApyProductId'] = maxApyProductId;
    data['maxApyInterestCurrency'] = maxApyInterestCurrency;
    data['maxApyInterestCurrencyId'] = maxApyInterestCurrencyId;
    return data;
  }
}

class MSXJCAppRecommendItem {
  String? currency;
  int? currencyId;
  num? balance;
  num? maxApy;
  String? maxApyStr;
  int? maxApyProductId;
  List<MSXJCProductItem>? productItems;

  MSXJCAppRecommendItem({
    this.currency,
    this.currencyId,
    this.balance,
    this.maxApy,
    this.maxApyStr,
    this.maxApyProductId,
    this.productItems,
  });

  MSXJCAppRecommendItem.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    currencyId = json['currencyId'];
    balance = json['balance'];
    maxApy = json['maxApy'];
    maxApyStr = json['maxApyStr'];
    maxApyProductId = json['maxApyProductId'];
    if (json['productItems'] != null) {
      productItems = <MSXJCProductItem>[];
      json['productItems'].forEach((v) {
        productItems!.add(MSXJCProductItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['balance'] = balance;
    data['maxApy'] = maxApy;
    data['maxApyStr'] = maxApyStr;
    data['maxApyProductId'] = maxApyProductId;
    data['productItems'] = productItems != null ? productItems!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

class MSXJCAppRecommendModel {
  List<MSXJCAppRecommendItem>? recommends;
  List<MSXJCAppRecommendItem>? others;

  MSXJCAppRecommendModel({
    this.recommends,
    this.others,
  });

  MSXJCAppRecommendModel.fromJson(Map<String, dynamic> json) {
    if (json['recommends'] != null) {
      recommends = <MSXJCAppRecommendItem>[];
      json['recommends'].forEach((v) {
        recommends!.add(MSXJCAppRecommendItem.fromJson(v));
      });
    }
    if (json['others'] != null) {
      others = <MSXJCAppRecommendItem>[];
      json['others'].forEach((v) {
        others!.add(MSXJCAppRecommendItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['recommends'] = recommends != null ? recommends!.map((v) => v.toJson()).toList() : [];
    data['others'] = others != null ? others!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}