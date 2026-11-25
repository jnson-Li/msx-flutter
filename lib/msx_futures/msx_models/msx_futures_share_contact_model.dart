
class MSXFuturesShareContactModel {
  String cnName = "";
  String enName = "";
  double areaDown = 0.0;
  double areaUp = 0.0;

  MSXFuturesShareContactModel({
    required this.cnName,
    required this.enName,
    required this.areaDown,
    required this.areaUp,
  });

  factory MSXFuturesShareContactModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesShareContactModel(
      cnName: map['cnName'] ?? '',
      enName: map['enName'] ?? '',
      areaDown: map['areaDown'] == null ? -100000000.00 : double.tryParse(
        '${map['areaDown']}',
      )! * 100,
      areaUp: map['areaUp'] == null ? 100000000.00 : double.tryParse('${map['areaUp']}')! * 100,
    );
  }
}
