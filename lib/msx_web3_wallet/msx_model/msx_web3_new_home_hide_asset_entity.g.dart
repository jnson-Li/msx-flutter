// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_new_home_hide_asset_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Web3NewHomeHideAssetEntity _$Web3NewHomeHideAssetEntityFromJson(
        Map<String, dynamic> json) =>
    Web3NewHomeHideAssetEntity(
      chainId: (json['chainId'] as num?)?.toInt() ?? 0,
      address: json['address'] as String? ?? '',
      lowValueHide: json['lowValueHide'] as bool? ?? false,
      highRiskHide: json['highRiskHide'] as bool? ?? false,
    );

Map<String, dynamic> _$Web3NewHomeHideAssetEntityToJson(
        Web3NewHomeHideAssetEntity instance) =>
    <String, dynamic>{
      'chainId': instance.chainId,
      'address': instance.address,
      'lowValueHide': instance.lowValueHide,
      'highRiskHide': instance.highRiskHide,
    };
