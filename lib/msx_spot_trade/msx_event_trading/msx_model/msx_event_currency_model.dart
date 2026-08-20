class MSXEventCurrencyModel {
  int symbolId;
  String symbol;
  String displaySymbol;
  List<MSXEventPeriodModel> periodList;

  String get displayName => displaySymbol.toUpperCase();

  MSXEventCurrencyModel({
    required this.symbolId,
    required this.symbol,
    required this.displaySymbol,
    required this.periodList,
  });


}

class MSXEventPeriodModel {
  int period;
  List<MSXEventDirectionModel> directionList;
  MSXEventPeriodModel({
    required this.period,
    required this.directionList,
  });
}

class MSXEventDirectionModel {
  int direction;
  String payRate;
  String minStakeAmount;
  String maxStakeAmount;
  MSXEventDirectionModel({
    required this.direction,
    required this.payRate,
    required this.minStakeAmount,
    required this.maxStakeAmount,
  });
}
