// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'swap_dex_routes_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SwapDexRoutesModel _$SwapDexRoutesModelFromJson(Map<String, dynamic> json) =>
    SwapDexRoutesModel(
      chainId: json['chainId'] as String?,
      fromTokenAmount: json['fromTokenAmount'] as String?,
      toTokenAmount: json['toTokenAmount'] as String?,
      tradeFee: json['tradeFee'] as String?,
      estimateGasFee: json['estimateGasFee'] as String?,
      router: json['router'] as String?,
      routerPercent: json['routerPercent'] as String?,
      priceImpactPercentage: json['priceImpactPercentage'] as String?,
      fromToken: json['fromToken'] == null
          ? null
          : SwapDexRoutesTokenModel.fromJson(
              json['fromToken'] as Map<String, dynamic>),
      toToken: json['toToken'] == null
          ? null
          : SwapDexRoutesTokenModel.fromJson(
              json['toToken'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$SwapDexRoutesModelToJson(SwapDexRoutesModel instance) =>
    <String, dynamic>{
      'chainId': instance.chainId,
      'fromTokenAmount': instance.fromTokenAmount,
      'toTokenAmount': instance.toTokenAmount,
      'tradeFee': instance.tradeFee,
      'estimateGasFee': instance.estimateGasFee,
      'router': instance.router,
      'routerPercent': instance.routerPercent,
      'priceImpactPercentage': instance.priceImpactPercentage,
      'fromToken': instance.fromToken,
      'toToken': instance.toToken,
    };

SwapDexRoutesTokenModel _$SwapDexRoutesTokenModelFromJson(
        Map<String, dynamic> json) =>
    SwapDexRoutesTokenModel(
      decimal: json['decimal'] as String?,
      isHoneyPot: json['isHoneyPot'] as bool?,
      taxRate: json['taxRate'] as String?,
      tokenContractAddress: json['tokenContractAddress'] as String?,
      tokenSymbol: json['tokenSymbol'] as String?,
      tokenUnitPrice: json['tokenUnitPrice'] as String?,
    );

Map<String, dynamic> _$SwapDexRoutesTokenModelToJson(
        SwapDexRoutesTokenModel instance) =>
    <String, dynamic>{
      'decimal': instance.decimal,
      'isHoneyPot': instance.isHoneyPot,
      'taxRate': instance.taxRate,
      'tokenContractAddress': instance.tokenContractAddress,
      'tokenSymbol': instance.tokenSymbol,
      'tokenUnitPrice': instance.tokenUnitPrice,
    };
