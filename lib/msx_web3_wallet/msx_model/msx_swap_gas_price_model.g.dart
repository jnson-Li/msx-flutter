// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swap_gas_price_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SwapGasPriceModel _$SwapGasPriceModelFromJson(Map<String, dynamic> json) =>
    SwapGasPriceModel(
      slowGasPrice: json['slowGasPrice'] as String?,
      normalGasPrice: json['normalGasPrice'] as String?,
      fastGasPrice: json['fastGasPrice'] as String?,
    );

Map<String, dynamic> _$SwapGasPriceModelToJson(SwapGasPriceModel instance) =>
    <String, dynamic>{
      'slowGasPrice': instance.slowGasPrice,
      'normalGasPrice': instance.normalGasPrice,
      'fastGasPrice': instance.fastGasPrice,
    };
