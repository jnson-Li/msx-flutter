/* 
// Example Usage
Map<String, dynamic> map = jsonDecode(<myJSONString>);
var myRootNode = Root.fromJson(map);
*/
class MSXLeverageBracket {
  //档位
  int? bracket;
  //维持保证金率
  String? maintMarginRate;
  //最大杠杆倍数
  String? maxLeverage;
  //该层对应的最大名义价值
  String? maxNominalValue;
  //最大起始保证金率
  String? maxStartMarginRate;
  //最小杠杆倍数
  String? minLeverage;
  //起始保证金率
  String? startMarginRate;
  //交易对
  String? symbol;

  MSXLeverageBracket(
      {this.symbol,
      this.bracket,
      this.maxNominalValue,
      this.maintMarginRate,
      this.startMarginRate,
      this.maxStartMarginRate,
      this.maxLeverage,
      this.minLeverage});

  MSXLeverageBracket.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    bracket = json['bracket'];
    maxNominalValue = json['maxNominalValue'];
    maintMarginRate = json['maintMarginRate'];
    startMarginRate = json['startMarginRate'];
    maxStartMarginRate = json['maxStartMarginRate'];
    maxLeverage = json['maxLeverage'];
    minLeverage = json['minLeverage'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['bracket'] = bracket;
    data['maxNominalValue'] = maxNominalValue;
    data['maintMarginRate'] = maintMarginRate;
    data['startMarginRate'] = startMarginRate;
    data['maxStartMarginRate'] = maxStartMarginRate;
    data['maxLeverage'] = maxLeverage;
    data['minLeverage'] = minLeverage;
    return data;
  }
}

class MSXLeverageBracketResult {
  String? symbol;
  List<MSXLeverageBracket?>? leverageBrackets;

  MSXLeverageBracketResult({this.symbol, this.leverageBrackets});

  MSXLeverageBracketResult.fromJson(Map<String, dynamic> json) {
    symbol = json['symbol'];
    if (json['leverageBrackets'] != null) {
      leverageBrackets = <MSXLeverageBracket>[];
      json['leverageBrackets'].forEach((v) {
        leverageBrackets!.add(MSXLeverageBracket.fromJson(v));
      },
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['symbol'] = symbol;
    data['leverageBrackets'] = leverageBrackets?.map((v) => v?.toJson()).toList();
    return data;
  }
}
