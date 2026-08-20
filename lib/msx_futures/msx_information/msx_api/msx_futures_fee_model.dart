class MSXFuturesFeeBean {
  String id;
  String time;
  String hour;
  String rate;
  String swap;

  MSXFuturesFeeBean(
      {required this.id, required this.time, required this.hour, required this.rate, required this.swap});

  factory MSXFuturesFeeBean.fromJson(Map<String, dynamic> json) {
    return MSXFuturesFeeBean(
      id: json['id'],
      time: json['time'],
      hour: json['hour'],
      rate: json['rate'],
      swap: json['swap'],
    );
  }
}