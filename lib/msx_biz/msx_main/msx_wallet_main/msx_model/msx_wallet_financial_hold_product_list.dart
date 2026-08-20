class MSXHoldProduct {
  String? buyProductId;
  String? coinType;
  String? createTime;
  String? defiCoinType;
  String? productId;
  String? productName;
  String? productNameCode;
  int? productType;
  String? totalIncome;
  String? yesterdayIncome;
  String? buyTotalAmount;

  MSXHoldProduct(
      {this.buyProductId,
      this.coinType,
      this.createTime,
      this.defiCoinType,
      this.productId,
      this.productName,
      this.productNameCode,
      this.productType,
      this.totalIncome,
      this.yesterdayIncome,
      this.buyTotalAmount});

  MSXHoldProduct.fromJson(Map<String, dynamic> json) {
    buyProductId = json['buyProductId'];
    coinType = json['coinType'];
    createTime = json['createTime'];
    defiCoinType = json['defiCoinType'];
    productId = json['productId'];
    productName = json['productName'];
    productNameCode = json['productNameCode'];
    productType = json['productType'];
    totalIncome = json['totalIncome'];
    yesterdayIncome = json['yesterdayIncome'];
    buyTotalAmount = json['buyTotalAmount'];
  }

  Map<String, String> toJson() {
    final Map<String, String> data = <String, String>{};
    data['buyProductId'] = buyProductId ?? "";
    data['coinType'] = coinType ?? "";
    data['createTime'] = createTime ?? "";
    data['defiCoinType'] = defiCoinType ?? "";
    data['productId'] = productId ?? "";
    data['productName'] = productName ?? "";
    data['productNameCode'] = productNameCode ?? "";
    data['productType'] = productType?.toString() ?? "";
    data['totalIncome'] = totalIncome ?? "";
    data['yesterdayIncome'] = yesterdayIncome ?? "";
    data['buyTotalAmount'] = buyTotalAmount ?? "";
    return data;
  }
}

class MSXWalletFinancialHoldProductListViewModel {
  bool? more;
  int? total;
  List<MSXHoldProduct?>? holdProduct;

  MSXWalletFinancialHoldProductListViewModel(
      {this.more, this.total, this.holdProduct});

  MSXWalletFinancialHoldProductListViewModel.fromJson(Map<String, dynamic> json) {
    more = json['more'];
    total = json['total'];
    if (json['data'] != null) {
      holdProduct = <MSXHoldProduct>[];
      json['data'].forEach((v) {
        holdProduct!.add(MSXHoldProduct.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['more'] = more;
    data['total'] = total;
    data['data'] = holdProduct?.map((v) => v?.toJson()).toList();
    return data;
  }
}
