class MSXFuturesLeverageResult {
  String symbol = "";
  List<MSXFuturesLeverageModel> leverageBrackets = [];
  MSXFuturesLeverageResult({
    required this.symbol,
    required this.leverageBrackets,
  });

  MSXFuturesLeverageResult.fromMap(Map<String, dynamic> json) {
    symbol = json['symbol'] ?? '';

    if (json['leverageBrackets'] != null) {
      leverageBrackets = [];
      json['leverageBrackets'].forEach((v) {
        leverageBrackets.add(MSXFuturesLeverageModel.fromMap(v));
      },
      );
    }
  }
}

class MSXFuturesLeverageModel {
  String maxLeverage = "";
  String maxNominalValue = "";
  String maintMarginRate = "";
  MSXFuturesLeverageModel({
    required this.maxLeverage,
    required this.maxNominalValue,
    required this.maintMarginRate,
  });

  factory MSXFuturesLeverageModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesLeverageModel(
      maxLeverage: map['maxLeverage'] ?? '',
      maxNominalValue: map['maxNominalValue'] ?? '',
      maintMarginRate: map['maintMarginRate'] ?? '',
    );
  }
}
