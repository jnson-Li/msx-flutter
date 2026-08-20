// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletEntity _$WalletEntityFromJson(Map<String, dynamic> json) => WalletEntity(
      chainType: json['a'] as String,
      source: json['c'] as String,
      address: json['u'] as String,
      pubKey: json['w'] as String,
      priKey: json['v'] as String,
      isBackUp: json['x'] as String,
      userId: json['y'] as String,
      account: (json['b'] as num).toInt(),
      name: json['d'] as String,
      solAddress: json['e'] as String,
      solPubKey: json['f'] as String,
      solPriKey: json['g'] as String,
      tronAddress: json['h'] as String,
      tronPubKey: json['i'] as String,
      tronPriKey: json['j'] as String,
      isVault: json['t'] as String? ?? 'false',
      data: json['z'] as String?,
      id: (json['id'] as num?)?.toInt(),
    );

Map<String, dynamic> _$WalletEntityToJson(WalletEntity instance) =>
    <String, dynamic>{
      'id': instance.id,
      'a': instance.chainType,
      'b': instance.account,
      'c': instance.source,
      'd': instance.name,
      'u': instance.address,
      'w': instance.pubKey,
      'v': instance.priKey,
      'e': instance.solAddress,
      'f': instance.solPubKey,
      'g': instance.solPriKey,
      'h': instance.tronAddress,
      'i': instance.tronPubKey,
      'j': instance.tronPriKey,
      'x': instance.isBackUp,
      'y': instance.userId,
      'z': instance.data,
      't': instance.isVault,
    };
