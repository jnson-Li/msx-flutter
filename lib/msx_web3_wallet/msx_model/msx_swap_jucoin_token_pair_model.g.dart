// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swap_jucoin_token_pair_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SwapJucoinTokenPairModel _$SwapJucoinTokenPairModelFromJson(
        Map<String, dynamic> json) =>
    SwapJucoinTokenPairModel(
      address: json['address'] as String?,
      token0: json['token0'] as String?,
      token0Name: json['token0Name'] as String?,
      token0Symbol: json['token0Symbol'] as String?,
      token0Decimal: json['token0Decimal'] as String?,
      token1: json['token1'] as String?,
      token1Name: json['token1Name'] as String?,
      token1Symbol: json['token1Symbol'] as String?,
      token1Decimal: json['token1Decimal'] as String?,
    );

Map<String, dynamic> _$SwapJucoinTokenPairModelToJson(
        SwapJucoinTokenPairModel instance) =>
    <String, dynamic>{
      'address': instance.address,
      'token0': instance.token0,
      'token0Name': instance.token0Name,
      'token0Symbol': instance.token0Symbol,
      'token0Decimal': instance.token0Decimal,
      'token1': instance.token1,
      'token1Name': instance.token1Name,
      'token1Symbol': instance.token1Symbol,
      'token1Decimal': instance.token1Decimal,
    };
