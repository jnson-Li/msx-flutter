// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserEntity _$UserEntityFromJson(Map<String, dynamic> json) => UserEntity(
      type: json['a'] as String? ?? "main",
      mnemonic: json['b'] as String? ?? "",
      userId: json['c'] as String,
      data: json['u'] as String? ?? "",
      id: (json['id'] as num?)?.toInt(),
      name: json['d'] as String? ?? "",
    );

Map<String, dynamic> _$UserEntityToJson(UserEntity instance) =>
    <String, dynamic>{
      'id': instance.id,
      'a': instance.type,
      'b': instance.mnemonic,
      'c': instance.userId,
      'u': instance.data,
      'd': instance.name,
    };
