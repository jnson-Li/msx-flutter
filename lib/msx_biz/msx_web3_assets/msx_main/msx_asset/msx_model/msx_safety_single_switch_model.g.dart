// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_single_switch_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetySingleSwitchModel _$SafetySingleSwitchModelFromJson(
        Map<String, dynamic> json) =>
    SafetySingleSwitchModel(
      result: json['result'] as bool?,
      autoTransfer: (json['autoTransfer'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SafetySingleSwitchModelToJson(
        SafetySingleSwitchModel instance) =>
    <String, dynamic>{
      'result': instance.result,
      'autoTransfer': instance.autoTransfer,
    };
