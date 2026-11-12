class MSXFundingSingleRatesModel {
  String? symbol;
  double? fundingRate;
  // 规则页按原始十进制格式化费率，不改变既有数值字段的调用契约。
  String? _rawFundingRate;
  String get fundingRateText => _rawFundingRate ?? fundingRate?.toString() ?? '';
  int? nextCollectionTime;

  MSXFundingSingleRatesModel({
    this.symbol,
    this.fundingRate,
    this.nextCollectionTime,
  });

  MSXFundingSingleRatesModel.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    _rawFundingRate = json['fundingRate']?.toString();
    fundingRate = double.tryParse(_rawFundingRate ?? '');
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
