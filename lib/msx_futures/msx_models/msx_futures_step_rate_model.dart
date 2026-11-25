

class MSXFuturesUserStepRateModel {
  /// 30日币本位合计
    String coinBasedTotalTradeVolume = "0";
    /// 折扣等级
    int discountLevel = 0;
    ///下一个等级相差的交易量
    String lackTradeVolume = "0";
    /// 当前等级保留天数
    int levelReturnDay = 0;
    /// marker费率
    String makerFee = "0";
    /// 下个等级交易量
    String nextLvTradeVolume = "0";
    /// taker费率
    String takerFee = "0";
    /// 近30天交易量
    String totalTradeVolume = "0";
    ///
    double ubasedTotalTradeVolume = 0;
    /// 大客户判断
    bool specialType = false;
  MSXFuturesUserStepRateModel.init();
  MSXFuturesUserStepRateModel({
    required this.coinBasedTotalTradeVolume,
    required this.discountLevel,
    required this.lackTradeVolume,
    required this.levelReturnDay,
    required this.makerFee,
    required this.nextLvTradeVolume,
    required this.takerFee,
    required this.totalTradeVolume,
    required this.ubasedTotalTradeVolume,
    required this.specialType,
  });

  Map<String, dynamic> toMap() {
    return {
      'coinBasedTotalTradeVolume': coinBasedTotalTradeVolume,
      'discountLevel': discountLevel,
      'lackTradeVolume': lackTradeVolume,
      'levelReturnDay': levelReturnDay,
      'makerFee': makerFee,
      'nextLvTradeVolume': nextLvTradeVolume,
      'takerFee': takerFee,
      'totalTradeVolume': totalTradeVolume,
      'ubasedTotalTradeVolume': ubasedTotalTradeVolume,
      'specialType': specialType,
    };
  }

  factory MSXFuturesUserStepRateModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesUserStepRateModel(
      coinBasedTotalTradeVolume: map['coinBasedTotalTradeVolume'] ?? '',
      discountLevel: int.tryParse('${map['discountLevel']}') ?? 0,
      lackTradeVolume: map['lackTradeVolume'] ?? '',
      levelReturnDay: int.tryParse('${map['levelReturnDay']}') ?? 0,
      makerFee: map['makerFee'] ?? '',
      nextLvTradeVolume: map['nextLvTradeVolume'] ?? '',
      takerFee: map['takerFee'] ?? '',
      totalTradeVolume: map['totalTradeVolume'] ?? '',
      ubasedTotalTradeVolume: double.tryParse(
        '${map['ubasedTotalTradeVolume']}',
      ) ?? 0.0,
      specialType: map['specialType'] ?? false,
    );
  }
}
