// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swap_approve_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SwapApproveModel _$SwapApproveModelFromJson(Map<String, dynamic> json) =>
    SwapApproveModel(
      data: json['data'] as String?,
      dexContractAddress: json['dexContractAddress'] as String?,
      gasLimit: json['gasLimit'] as String?,
      gasPrice: json['gasPrice'] as String?,
      allowance: json['allowance'] as String?,
    );

Map<String, dynamic> _$SwapApproveModelToJson(SwapApproveModel instance) =>
    <String, dynamic>{
      'data': instance.data,
      'dexContractAddress': instance.dexContractAddress,
      'gasLimit': instance.gasLimit,
      'gasPrice': instance.gasPrice,
      'allowance': instance.allowance,
    };
