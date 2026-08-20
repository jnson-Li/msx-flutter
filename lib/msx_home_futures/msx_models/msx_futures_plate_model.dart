
class MSXJCFuturesPlateModel {
  /// ID
  int id = -1;
  /// 名称
  String plate = "";

  MSXJCFuturesPlateModel({
    required this.id,
    required this.plate,
  });

  factory MSXJCFuturesPlateModel.fromMap(Map<String, dynamic> map) {
    return MSXJCFuturesPlateModel(
      id: map['id']?.toInt() ?? 0,
      plate: map['plate'] ?? ''
    );
  }
}
