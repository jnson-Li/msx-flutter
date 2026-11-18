import 'k_entity.dart';

class KLineEntity extends KEntity {
  late double open;
  late double high;
  late double low;
  late double close;
  late double vol;
  late double? amount;

  /// 成交额。仅部分市场（如合约）提供，为空时浮窗不展示成交额行。
  double? turnover;
  double? change;
  double? ratio;
  int? time;

  KLineEntity.fromCustom({
    this.amount,
    this.turnover,
    required this.open,
    required this.close,
    this.change,
    this.ratio,
    required this.time,
    required this.high,
    required this.low,
    required this.vol,
  });

  KLineEntity.fromFuturesJson(Map<String, dynamic> json) {
    open = double.tryParse(json['o'] as String) ?? 0;
    high = double.tryParse(json['h'] as String) ?? 0;
    low = double.tryParse(json['l'] as String) ?? 0;
    close = double.tryParse(json['c'] as String) ?? 0;
    vol = double.tryParse(json['v'] as String) ?? 0;
    amount = double.tryParse(json['a'] as String) ?? 0;
    int? tempTime = json['t']?.toInt();
    time = tempTime;
  }

  KLineEntity.fromOnChainJson(Map<String, dynamic> json) {
    open = double.tryParse(json['o'] as String) ?? 0;
    high = double.tryParse(json['h'] as String) ?? 0;
    low = double.tryParse(json['l'] as String) ?? 0;
    close = double.tryParse(json['c'] as String) ?? 0;
    vol = double.tryParse(json['v'] as String) ?? 0;
    amount = double.tryParse(json['q'] as String) ?? 0;
    int? tempTime = (json['t']?.toInt() ?? 0) * 1000;
    time = tempTime;
  }
  
  KLineEntity.fromJson(Map<String, dynamic> json) {
    open = json['open']?.toDouble() ?? 0;
    high = json['high']?.toDouble() ?? 0;
    low = json['low']?.toDouble() ?? 0;
    close = json['close']?.toDouble() ?? 0;
    vol = json['vol']?.toDouble() ?? 0;
    amount = json['amount']?.toDouble();
    turnover = json['turnover']?.toDouble();
    int? tempTime = json['time']?.toInt();
    //兼容火币数据
    if (tempTime == null) {
      tempTime = json['id']?.toInt() ?? 0;
      tempTime = tempTime! * 1000;
    }
    time = tempTime;
    ratio = json['ratio']?.toDouble();
    change = json['change']?.toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['time'] = this.time;
    data['open'] = this.open;
    data['close'] = this.close;
    data['high'] = this.high;
    data['low'] = this.low;
    data['vol'] = this.vol;
    data['amount'] = this.amount;
    data['turnover'] = turnover;
    data['ratio'] = this.ratio;
    data['change'] = this.change;
    return data;
  }

  @override
  String toString() {
    return 'K{open: $open, high: $high, low: $low, close: $close, vol: $vol, time: $time, amount: $amount, turnover: $turnover, ratio: $ratio, change: $change}';
  }
}
