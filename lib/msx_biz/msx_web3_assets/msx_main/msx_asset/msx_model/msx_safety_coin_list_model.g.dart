// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_coin_list_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyCoinListModel _$SafetyCoinListModelFromJson(Map<String, dynamic> json) =>
    SafetyCoinListModel(
      (json['currencyId'] as num?)?.toInt(),
      json['currency'] as String?,
      (json['chainId'] as num?)?.toInt(),
      json['chain'] as String?,
      json['contract'] as String?,
      (json['depositWithdrawEnabled'] as num?)?.toInt(),
      (json['displayEnabled'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SafetyCoinListModelToJson(
        SafetyCoinListModel instance) =>
    <String, dynamic>{
      'currencyId': instance.currencyId,
      'currency': instance.currency,
      'chainId': instance.chainId,
      'chain': instance.chain,
      'contract': instance.contract,
      'depositWithdrawEnabled': instance.depositWithdrawEnabled,
      'displayEnabled': instance.displayEnabled,
    };
