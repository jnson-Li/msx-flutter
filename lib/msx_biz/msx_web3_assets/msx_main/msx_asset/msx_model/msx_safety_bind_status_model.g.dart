// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_bind_status_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyBindStatusModel _$SafetyBindStatusModelFromJson(
        Map<String, dynamic> json) =>
    SafetyBindStatusModel(
      message: json['message'] as String?,
      bindStatus: (json['bindStatus'] as num?)?.toInt(),
      address: json['address'] as String?,
      success: json['success'] as bool?,
    );

Map<String, dynamic> _$SafetyBindStatusModelToJson(
        SafetyBindStatusModel instance) =>
    <String, dynamic>{
      'success': instance.success,
      'address': instance.address,
      'message': instance.message,
      'bindStatus': instance.bindStatus,
    };
