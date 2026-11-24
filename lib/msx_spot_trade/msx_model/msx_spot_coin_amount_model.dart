// 币种资产
class MSXSpotCoinAmountModel {
  List<MSXAsset>? assets;
  String? convert; //折算币种

  MSXSpotCoinAmountModel({this.assets});

  MSXSpotCoinAmountModel.fromJson(Map<String, dynamic> json) {
    if (json['assets'] != null) {
      assets = <MSXAsset>[];
      json['assets'].forEach((v) {
        assets!.add(MSXAsset.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['assets'] = assets?.map((v) => v.toJson()).toList();
    return data;
  }
}

class MSXAsset {
  String? availableAmount; //可用数量金额
  String? currency; //币种
  num? currencyId; //币种
  String? frozenAmount; //冻结金额
  String? totalAmount; //总金额
  String? convertAmount; //折合金额
  String? logo; //资产的币种logo
  String? fullName; //
  MSXAsset({
    this.availableAmount,
    this.currency,
  });

  MSXAsset.fromJson(Map<String, dynamic> json) {
    availableAmount = json['availableAmount'];
    currencyId = json['currencyId'];
    currency = json['currency'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['availableAmount'] = availableAmount;
    data['currency'] = currency;
    return data;
  }
}
