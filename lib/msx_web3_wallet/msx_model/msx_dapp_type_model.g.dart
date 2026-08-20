// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dapp_type_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DappTypeModelData _$DappTypeModelDataFromJson(Map<String, dynamic> json) =>
    DappTypeModelData(
      name: json['name'] as String?,
      value: (json['value'] as num?)?.toInt(),
    );

Map<String, dynamic> _$DappTypeModelDataToJson(DappTypeModelData instance) =>
    <String, dynamic>{
      'name': instance.name,
      'value': instance.value,
    };

DappTypleListModel _$DappTypleListModelFromJson(Map<String, dynamic> json) =>
    DappTypleListModel(
      id: (json['id'] as num?)?.toInt(),
      chainId: (json['chainId'] as num?)?.toInt(),
      name: json['name'] as String?,
      url: json['url'] as String?,
      logo: json['logo'] as String?,
      intro: json['intro'] as String?,
    );

Map<String, dynamic> _$DappTypleListModelToJson(DappTypleListModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'chainId': instance.chainId,
      'name': instance.name,
      'url': instance.url,
      'logo': instance.logo,
      'intro': instance.intro,
    };
