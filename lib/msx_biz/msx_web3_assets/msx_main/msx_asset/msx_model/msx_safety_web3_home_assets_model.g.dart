// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_web3_home_assets_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyWeb3HomeAssetsModel _$SafetyWeb3HomeAssetsModelFromJson(
        Map<String, dynamic> json) =>
    SafetyWeb3HomeAssetsModel(
      json['total_usdt_amount'] as String?,
      (json['list'] as List<dynamic>?)
          ?.map(
              (e) => SafetyWeb3HomeListData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$SafetyWeb3HomeAssetsModelToJson(
        SafetyWeb3HomeAssetsModel instance) =>
    <String, dynamic>{
      'total_usdt_amount': instance.total_usdt_amount,
      'list': instance.list,
    };

SafetyWeb3HomeListData _$SafetyWeb3HomeListDataFromJson(
        Map<String, dynamic> json) =>
    SafetyWeb3HomeListData(
      json['name'] as String?,
      json['symbol'] as String?,
      json['icon'] as String?,
      json['amount'] as String?,
      (json['chain_id'] as num?)?.toInt(),
      json['contract_address'] as String?,
      (json['token_decimal'] as num?)?.toInt(),
      json['usdt_amount'] as String?,
      json['usdt_price'] as String?,
    );

Map<String, dynamic> _$SafetyWeb3HomeListDataToJson(
        SafetyWeb3HomeListData instance) =>
    <String, dynamic>{
      'amount': instance.amount,
      'chain_id': instance.chain_id,
      'contract_address': instance.contract_address,
      'icon': instance.icon,
      'name': instance.name,
      'symbol': instance.symbol,
      'token_decimal': instance.token_decimal,
      'usdt_amount': instance.usdt_amount,
      'usdt_price': instance.usdt_price,
    };
