// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cex_futures_plate.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CexFuturesPlate _$CexFuturesPlateFromJson(Map<String, dynamic> json) =>
    CexFuturesPlate(
      id: (json['id'] as num).toInt(),
      parentId: (json['parentId'] as num).toInt(),
      level: (json['level'] as num).toInt(),
      plate: json['plate'] as String,
      plateCode: json['plateCode'] as String,
      subPlates: (json['subPlates'] as List<dynamic>?)
          ?.map((e) => CexFuturesPlate.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$CexFuturesPlateToJson(CexFuturesPlate instance) =>
    <String, dynamic>{
      'id': instance.id,
      'parentId': instance.parentId,
      'level': instance.level,
      'plate': instance.plate,
      'plateCode': instance.plateCode,
      'subPlates': instance.subPlates,
    };
