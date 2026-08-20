// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swap_token_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SwapTokenModel _$SwapTokenModelFromJson(Map<String, dynamic> json) =>
    SwapTokenModel(
      decimals: json['decimals'] as String?,
      contractAddress: json['contractAddress'] as String?,
      logoUrl: json['logoUrl'] as String?,
      name: json['name'] as String?,
      symbol: json['symbol'] as String?,
      price: json['price'] as String?,
      balance: json['balance'] as String?,
      fee: json['fee'] as String?,
      usdtAmount: json['usdtAmount'] as String?,
    );

Map<String, dynamic> _$SwapTokenModelToJson(SwapTokenModel instance) =>
    <String, dynamic>{
      'decimals': instance.decimals,
      'contractAddress': instance.contractAddress,
      'logoUrl': instance.logoUrl,
      'name': instance.name,
      'symbol': instance.symbol,
      'price': instance.price,
      'balance': instance.balance,
      'fee': instance.fee,
      'usdtAmount': instance.usdtAmount,
    };
