import 'package:json_annotation/json_annotation.dart';
part 'msx_futures_plate.g.dart';

@JsonSerializable()
class CexFuturesPlate {
  final int id;
  final int parentId;
  final int level;
  final String plate;
  final String plateCode;
  final List<CexFuturesPlate>? subPlates;

  CexFuturesPlate({required this.id, required this.parentId, required this.level, required this.plate, required this.plateCode, this.subPlates});
  
  factory CexFuturesPlate.fromJson(Map<String, dynamic> json) => _$CexFuturesPlateFromJson(
    json,
  );

  Map<String, dynamic> toJson() => _$CexFuturesPlateToJson(this);
}