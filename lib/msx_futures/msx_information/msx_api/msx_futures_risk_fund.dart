class MSXRiskFundBean {
  String id;
  String date;
  String time;
  String amount;
  String unit;

  MSXRiskFundBean(
      {required this.id,
      required this.date,
      required this.time,
      required this.amount,
      required this.unit});

  factory MSXRiskFundBean.fromJson(Map<String, dynamic> json) {
    return MSXRiskFundBean(
      id: json['id'],
      date: json['date'],
      time: json['time'],
      amount: json['amount'],
      unit: json['unit'],
    );
  }
}
