/// 表中点的位置
class ChartPointEntity {
  int time;
  double value;

  ChartPointEntity({required this.time, required this.value});

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['time'] = time;
    data['value'] = value;
    return data;
  }

  static ChartPointEntity? fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return ChartPointEntity(time: json['time'], value: json['value']);
    }
    return null;
  }
}
