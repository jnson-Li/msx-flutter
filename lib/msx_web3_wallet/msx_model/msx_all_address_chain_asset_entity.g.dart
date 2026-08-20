// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'all_address_chain_asset_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AllAddressChainAssetResult _$AllAddressChainAssetResultFromJson(
        Map<String, dynamic> json) =>
    AllAddressChainAssetResult(
      address: json['address'] as String?,
      asset: (json['asset'] as List<dynamic>?)
          ?.map((e) => AllAddressChainAssetResultAsset.fromJson(
              e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$AllAddressChainAssetResultToJson(
        AllAddressChainAssetResult instance) =>
    <String, dynamic>{
      'address': instance.address,
      'asset': instance.asset,
    };

AllAddressChainAssetResultAsset _$AllAddressChainAssetResultAssetFromJson(
        Map<String, dynamic> json) =>
    AllAddressChainAssetResultAsset(
      usdtAmount: json['usdtAmount'] as String?,
      chainId: (json['chainId'] as num?)?.toInt(),
    );

Map<String, dynamic> _$AllAddressChainAssetResultAssetToJson(
        AllAddressChainAssetResultAsset instance) =>
    <String, dynamic>{
      'chainId': instance.chainId,
      'usdtAmount': instance.usdtAmount,
    };
