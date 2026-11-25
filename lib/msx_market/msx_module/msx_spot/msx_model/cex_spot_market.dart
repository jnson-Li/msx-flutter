import 'package:json_annotation/json_annotation.dart';
part 'msx_spot_market.g.dart';

@JsonSerializable()
class CexSpotPlate {
  final int id;
  final int parentId;
  final int level;
  final String plate;
  final String plateCode;
  final List<CexSpotPlate>? subPlates;

  CexSpotPlate({required this.id, required this.parentId, required this.level, required this.plate, required this.plateCode, this.subPlates});
  
  factory CexSpotPlate.fromJson(Map<String, dynamic> json) => _$CexSpotPlateFromJson(
    json,
  );

  Map<String, dynamic> toJson() => _$CexSpotPlateToJson(this);
}