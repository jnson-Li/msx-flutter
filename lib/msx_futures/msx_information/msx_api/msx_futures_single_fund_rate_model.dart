class MSXFundingSingleRatesModel {
  String? symbol;
  double? fundingRate;
  int? nextCollectionTime;

  MSXFundingSingleRatesModel({
    this.symbol,
    this.fundingRate,
    this.nextCollectionTime,
  });

  MSXFundingSingleRatesModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    fundingRate = json['fundingRate'];
    nextCollectionTime = json['nextCollectionTime'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['fundingRate'] = fundingRate;
    data['nextCollectionTime'] = nextCollectionTime;
    return data;
  }
}
