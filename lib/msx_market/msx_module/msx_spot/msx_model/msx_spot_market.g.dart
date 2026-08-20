// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cex_spot_market.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CexSpotPlate _$CexSpotPlateFromJson(Map<String, dynamic> json) => CexSpotPlate(
      id: (json['id'] as num).toInt(),
      parentId: (json['parentId'] as num).toInt(),
      level: (json['level'] as num).toInt(),
      plate: json['plate'] as String,
      plateCode: json['plateCode'] as String,
      subPlates: (json['subPlates'] as List<dynamic>?)
          ?.map((e) => CexSpotPlate.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$CexSpotPlateToJson(CexSpotPlate instance) =>
    <String, dynamic>{
      'id': instance.id,
      'parentId': instance.parentId,
      'level': instance.level,
      'plate': instance.plate,
      'plateCode': instance.plateCode,
      'subPlates': instance.subPlates,
    };
