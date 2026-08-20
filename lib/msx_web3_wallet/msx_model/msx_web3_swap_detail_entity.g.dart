// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_swap_detail_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Web3SwapDetailEntity _$Web3SwapDetailEntityFromJson(
        Map<String, dynamic> json) =>
    Web3SwapDetailEntity(
      chainId: (json['chainId'] as num?)?.toInt(),
      chainName: json['chainName'] as String?,
      status: json['status'] as String?,
      chainLogo: json['chainLogo'] as String?,
      fromTokenSymbol: json['fromTokenSymbol'] as String?,
      fromTokenAmount: json['fromTokenAmount'] as String?,
      fromTokenLogo: json['fromTokenLogo'] as String?,
      fromAddress: json['fromAddress'] as String?,
      toTokenSymbol: json['toTokenSymbol'] as String?,
      toTokenAmount: json['toTokenAmount'] as String?,
      toTokenLogo: json['toTokenLogo'] as String?,
      toAddress: json['toAddress'] as String?,
      createAt: (json['createAt'] as num?)?.toInt(),
      txTime: (json['txTime'] as num?)?.toInt(),
      txhash: json['txhash'] as String?,
    )
      ..chainSymbol = json['chainSymbol'] as String?
      ..chainDecimal = (json['chainDecimal'] as num?)?.toInt()
      ..estFromTokenAmount = json['estFromTokenAmount'] as String?
      ..fromTokenDecimals = (json['fromTokenDecimals'] as num?)?.toInt()
      ..estToTokenAmount = json['estToTokenAmount'] as String?
      ..toTokenDecimals = (json['toTokenDecimals'] as num?)?.toInt()
      ..gasUsed = json['gasUsed'] as String?
      ..gasPrice = json['gasPrice'] as String?
      ..txFeeDollar = json['txFeeDollar'] as String?;

Map<String, dynamic> _$Web3SwapDetailEntityToJson(
        Web3SwapDetailEntity instance) =>
    <String, dynamic>{
      'chainId': instance.chainId,
      'chainName': instance.chainName,
      'chainLogo': instance.chainLogo,
      'chainSymbol': instance.chainSymbol,
      'chainDecimal': instance.chainDecimal,
      'status': instance.status,
      'fromTokenSymbol': instance.fromTokenSymbol,
      'estFromTokenAmount': instance.estFromTokenAmount,
      'fromTokenAmount': instance.fromTokenAmount,
      'fromTokenLogo': instance.fromTokenLogo,
      'fromAddress': instance.fromAddress,
      'fromTokenDecimals': instance.fromTokenDecimals,
      'toTokenSymbol': instance.toTokenSymbol,
      'estToTokenAmount': instance.estToTokenAmount,
      'toTokenAmount': instance.toTokenAmount,
      'toTokenLogo': instance.toTokenLogo,
      'toAddress': instance.toAddress,
      'toTokenDecimals': instance.toTokenDecimals,
      'createAt': instance.createAt,
      'txTime': instance.txTime,
      'txhash': instance.txhash,
      'gasUsed': instance.gasUsed,
      'gasPrice': instance.gasPrice,
      'txFeeDollar': instance.txFeeDollar,
    };
