// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_status_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyStatusModel _$SafetyStatusModelFromJson(Map<String, dynamic> json) =>
    SafetyStatusModel(
      userId: (json['userId'] as num?)?.toInt(),
      openStatus: (json['openStatus'] as num?)?.toInt(),
      bindStatus: (json['bindStatus'] as num?)?.toInt(),
      address: json['address'] as String?,
      gasMode: (json['gasMode'] as num?)?.toInt(),
      minGasFee: json['minGasFee'] as String?,
      message: json['message'] as String?,
    );

Map<String, dynamic> _$SafetyStatusModelToJson(SafetyStatusModel instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'openStatus': instance.openStatus,
      'bindStatus': instance.bindStatus,
      'address': instance.address,
      'gasMode': instance.gasMode,
      'minGasFee': instance.minGasFee,
      'message': instance.message,
    };
