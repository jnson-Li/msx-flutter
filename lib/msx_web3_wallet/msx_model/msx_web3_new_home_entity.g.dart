// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_new_home_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Web3NewHomeData _$Web3NewHomeDataFromJson(Map<String, dynamic> json) =>
    Web3NewHomeData(
      assets: (json['assets'] as List<dynamic>?)
          ?.map(
              (e) => Web3NewHomeDataAssets.fromJson(e as Map<String, dynamic>))
          .toList(),
      points: (json['points'] as List<dynamic>?)
          ?.map(
              (e) => Web3NewHomeDataPoints.fromJson(e as Map<String, dynamic>))
          .toList(),
      priceChange: json['priceChange'] == null
          ? null
          : Web3NewHomeDataPriceChange.fromJson(
              json['priceChange'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$Web3NewHomeDataToJson(Web3NewHomeData instance) =>
    <String, dynamic>{
      'priceChange': instance.priceChange,
      'points': instance.points,
      'assets': instance.assets,
    };

Web3NewHomeDataPriceChange _$Web3NewHomeDataPriceChangeFromJson(
        Map<String, dynamic> json) =>
    Web3NewHomeDataPriceChange(
      ratePercent: json['ratePercent'] as String?,
      amount: json['amount'] as String?,
    );

Map<String, dynamic> _$Web3NewHomeDataPriceChangeToJson(
        Web3NewHomeDataPriceChange instance) =>
    <String, dynamic>{
      'ratePercent': instance.ratePercent,
      'amount': instance.amount,
    };

Web3NewHomeDataPoints _$Web3NewHomeDataPointsFromJson(
        Map<String, dynamic> json) =>
    Web3NewHomeDataPoints(
      timestamp: (json['timestamp'] as num?)?.toInt(),
      usdtAmount: json['usdtAmount'] as String?,
    );

Map<String, dynamic> _$Web3NewHomeDataPointsToJson(
        Web3NewHomeDataPoints instance) =>
    <String, dynamic>{
      'timestamp': instance.timestamp,
      'usdtAmount': instance.usdtAmount,
    };

Web3NewHomeDataAssets _$Web3NewHomeDataAssetsFromJson(
        Map<String, dynamic> json) =>
    Web3NewHomeDataAssets(
      chainId: (json['chainId'] as num?)?.toInt(),
      symbol: json['symbol'] as String?,
      name: json['name'] as String?,
      icon: json['icon'] as String?,
      usdtAmount: json['usdtAmount'] as String?,
      amount: json['amount'] as String?,
      ratePercent: json['ratePercent'] as String?,
      usdtPrice: json['usdtPrice'] as String?,
      tokenDecimal: (json['tokenDecimal'] as num?)?.toInt(),
    )..contractAddress = json['contractAddress'] as String?;

Map<String, dynamic> _$Web3NewHomeDataAssetsToJson(
        Web3NewHomeDataAssets instance) =>
    <String, dynamic>{
      'chainId': instance.chainId,
      'symbol': instance.symbol,
      'name': instance.name,
      'icon': instance.icon,
      'ratePercent': instance.ratePercent,
      'contractAddress': instance.contractAddress,
      'usdtAmount': instance.usdtAmount,
      'usdtPrice': instance.usdtPrice,
      'amount': instance.amount,
      'tokenDecimal': instance.tokenDecimal,
    };
