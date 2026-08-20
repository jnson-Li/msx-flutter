// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_token_meta_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TokenMetaModel _$TokenMetaModelFromJson(Map<String, dynamic> json) =>
    TokenMetaModel(
      name: json['name'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      address: json['address'] as String? ?? '',
      decimals: (json['decimals'] as num?)?.toInt() ?? 18,
      chainId: (json['chainId'] as num?)?.toInt() ?? 1,
      logo: json['logo'] as String?,
    );

Map<String, dynamic> _$TokenMetaModelToJson(TokenMetaModel instance) =>
    <String, dynamic>{
      'name': instance.name,
      'address': instance.address,
      'symbol': instance.symbol,
      'decimals': instance.decimals,
      'logo': instance.logo,
      'chainId': instance.chainId,
    };
