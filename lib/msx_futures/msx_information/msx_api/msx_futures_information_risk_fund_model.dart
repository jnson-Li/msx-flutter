// 风险保障基金分页

class MSXRiskFundPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXRiskFundModel?>? items;

  MSXRiskFundPaging({this.hasNext, this.hasPrev, this.items});

  MSXRiskFundPaging.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXRiskFundModel>[];
      json['items'].forEach((v) {
        items!.add(MSXRiskFundModel.fromJson(v));
      },
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

class MSXRiskFundModel {
  String? id;
  String? coin;
  String? amount;
  int? createdTime;

  MSXRiskFundModel(
      {this.id,
      this.coin,
      this.amount,
      this.createdTime});

  MSXRiskFundModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    coin = json['coin'];
    amount = json['amount'];
    createdTime = json['createdTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['coin'] = coin;
    data['amount'] = amount;
    data['createdTime'] = createdTime;
    return data;
  }
}
