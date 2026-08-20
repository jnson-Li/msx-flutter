class MSXFuturesPositionBillModel {
  /// 已平数量（张）
    String closePositionSize = "";
    /// 持仓(开仓)均价
    String entryPrice = "";
    int id = 0;
    /// ADD:开仓 SUB:平仓
    String openSide = "";
    /// 仓位方向
    String positionSide = "";
    /// 持仓数量（张）
    String positionSize = "";
    /// 交易对
    String symbol = "";
    /// 时间
    int time = 0;
  MSXFuturesPositionBillModel({
    required this.closePositionSize,
    required this.entryPrice,
    required this.id,
    required this.openSide,
    required this.positionSide,
    required this.positionSize,
    required this.symbol,
    required this.time,
  });

  Map<String, dynamic> toMap() {
    return {
      'closePositionSize': closePositionSize,
      'entryPrice': entryPrice,
      'id': id,
      'openSide': openSide,
      'positionSide': positionSide,
      'positionSize': positionSize,
      'symbol': symbol,
      'time': time,
    };
  }

  factory MSXFuturesPositionBillModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesPositionBillModel(
      closePositionSize: map['closePositionSize'] ?? '',
      entryPrice: map['entryPrice'] ?? '',
      id: int.tryParse('${map['id']}') ?? 0,
      openSide: map['openSide'] ?? '',
      positionSide: map['positionSide'] ?? '',
      positionSize: map['positionSize'] ?? '',
      symbol: map['symbol'] ?? '',
      time: int.tryParse('${map['time']}') ?? 0,
    );
  }
}
