// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'token_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TokenEntity _$TokenEntityFromJson(Map<String, dynamic> json) => TokenEntity(
      chain: json['a'] as String,
      address: json['b'] as String,
      userId: json['c'] as String,
      symbol: json['u'] as String,
      name: json['x'] as String,
      account: (json['d'] as num).toInt(),
      decimal: json['v'] as String,
      data: json['w'] as String? ?? "",
      id: (json['id'] as num?)?.toInt(),
    );

Map<String, dynamic> _$TokenEntityToJson(TokenEntity instance) =>
    <String, dynamic>{
      'id': instance.id,
      'a': instance.chain,
      'b': instance.address,
      'c': instance.userId,
      'd': instance.account,
      'u': instance.symbol,
      'v': instance.decimal,
      'x': instance.name,
      'w': instance.data,
    };
