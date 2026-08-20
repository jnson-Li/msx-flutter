// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'jc_refer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

JcReferJson _$JcReferJsonFromJson(Map<String, dynamic> json) => JcReferJson(
      symbol: json['symbol'] as String?,
      url: json['url'] as String?,
      isNullable: json['isNullable'] as bool?,
      bound: json['bound'] == null ? null : JcReferJson.fromJson(json['bound'] as Map<String, dynamic>),
      types: (json['types'] as List<dynamic>?)?.map((e) => JcReferJson.fromJson(e as Map<String, dynamic>)).toList(),
    );

Map<String, dynamic> _$JcReferJsonToJson(JcReferJson instance) => <String, dynamic>{
      'symbol': instance.symbol,
      'url': instance.url,
      'isNullable': instance.isNullable,
      'bound': instance.bound,
      'types': instance.types,
    };
