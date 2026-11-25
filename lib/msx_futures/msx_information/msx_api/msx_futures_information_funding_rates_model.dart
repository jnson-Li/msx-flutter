// 资金费率分页

class MSXFundingRatesPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXFundingRatesModel?>? items;

  MSXFundingRatesPaging({this.hasNext, this.hasPrev, this.items});

  MSXFundingRatesPaging.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXFundingRatesModel>[];
      json['items'].forEach((v) {
        items!.add(MSXFundingRatesModel.fromJson(v));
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

class MSXFundingRatesModel {
  String? id;
  String? symbol;
  String? fundingRate;
  int? createdTime;
  int? collectionInternal;

  MSXFundingRatesModel(
      {this.symbol,
      this.id,
      this.fundingRate,
      this.createdTime,
      this.collectionInternal});

  MSXFundingRatesModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    id = json['id'];
    fundingRate = json['fundingRate'];
    createdTime = json['createdTime'];
    collectionInternal = json['collectionInternal'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['id'] = id;
    data['fundingRate'] = fundingRate;
    data['createdTime'] = createdTime;
    data['collectionInternal'] = collectionInternal;
    return data;
  }
}
