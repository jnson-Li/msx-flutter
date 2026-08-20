// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swap_exchange_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SwapExchangeModel _$SwapExchangeModelFromJson(Map<String, dynamic> json) =>
    SwapExchangeModel(
      tx: json['tx'] == null
          ? null
          : SwapExchangeTxModel.fromJson(json['tx'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$SwapExchangeModelToJson(SwapExchangeModel instance) =>
    <String, dynamic>{
      'tx': instance.tx,
    };

SwapExchangeTxModel _$SwapExchangeTxModelFromJson(Map<String, dynamic> json) =>
    SwapExchangeTxModel(
      signatureData: (json['signatureData'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      toTokenAmount: json['toTokenAmount'] as String?,
      from: json['from'] as String?,
      to: json['to'] as String?,
      value: json['value'] as String?,
      data: json['data'] as String?,
      gas: json['gas'] as String?,
      gasPrice: json['gasPrice'] as String?,
      maxPriorityFeePerGas: json['maxPriorityFeePerGas'] as String?,
    );

Map<String, dynamic> _$SwapExchangeTxModelToJson(
        SwapExchangeTxModel instance) =>
    <String, dynamic>{
      'signatureData': instance.signatureData,
      'toTokenAmount': instance.toTokenAmount,
      'from': instance.from,
      'to': instance.to,
      'value': instance.value,
      'data': instance.data,
      'gas': instance.gas,
      'gasPrice': instance.gasPrice,
      'maxPriorityFeePerGas': instance.maxPriorityFeePerGas,
    };
