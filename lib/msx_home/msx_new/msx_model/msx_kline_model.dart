class MSXKLineModel {
  /// 开盘时间（毫秒时间戳）
  final int time;

  /// 开盘价
  final double open;

  /// 收盘价
  final double close;

  /// 最高价
  final double high;

  /// 最低价
  final double low;

  /// 成交量
  final double quantity;

  /// 成交额
  final double volume;

  /// 方便直接使用的 DateTime
  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(time);

  MSXKLineModel({
    required this.time,
    required this.open,
    required this.close,
    required this.high,
    required this.low,
    required this.quantity,
    required this.volume,
  });

  /// 从 JSON 创建对象
  factory MSXKLineModel.fromJson(Map<String, dynamic> json) {
    return MSXKLineModel(
      time: json['t'] is int
          ? json['t']
          : int.tryParse(
            json['t'].toString(),
          ) ?? 0,
      open: double.tryParse(json['o'].toString()) ?? 0,
      close: double.tryParse(json['c'].toString()) ?? 0,
      high: double.tryParse(json['h'].toString()) ?? 0,
      low: double.tryParse(json['l'].toString()) ?? 0,
      quantity: double.tryParse(json['q'].toString()) ?? 0,
      volume: double.tryParse(json['v'].toString()) ?? 0,
    );
  }

  /// 转 JSON
  Map<String, dynamic> toJson() {
    return {
      't': time,
      'o': open.toString(),
      'c': close.toString(),
      'h': high.toString(),
      'l': low.toString(),
      'q': quantity.toString(),
      'v': volume.toString(),
    };
  }

  @override
  String toString() {
    return 'MSXKLineModel(time: $time, open: $open, close: $close, high: $high, low: $low, quantity: $quantity, volume: $volume)';
  }
}
