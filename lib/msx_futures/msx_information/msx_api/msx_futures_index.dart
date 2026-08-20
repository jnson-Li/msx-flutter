class MSXFuturesIndex {
  String date;
  String time;
  String amount;
  String unit;

  MSXFuturesIndex(
      {required this.date,
      required this.time,
      required this.amount,
      required this.unit});

  factory MSXFuturesIndex.fromJson(Map<String, dynamic> json) {
    return MSXFuturesIndex(
      date: json['date'],
      time: json['time'],
      amount: json['amount'],
      unit: json['unit'],
    );
  }
}
