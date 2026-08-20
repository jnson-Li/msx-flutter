// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_deposit_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AutoDepositModel _$AutoDepositModelFromJson(Map<String, dynamic> json) =>
    AutoDepositModel(
      (json['pageCount'] as num?)?.toInt(),
      (json['items'] as List<dynamic>?)
          ?.map((e) => AutoDepositList.fromJson(e as Map<String, dynamic>))
          .toList(),
      (json['totalCount'] as num?)?.toInt(),
    );

Map<String, dynamic> _$AutoDepositModelToJson(AutoDepositModel instance) =>
    <String, dynamic>{
      'totalCount': instance.totalCount,
      'pageCount': instance.pageCount,
      'items': instance.items,
    };

AutoDepositList _$AutoDepositListFromJson(Map<String, dynamic> json) =>
    AutoDepositList(
      (json['id'] as num?)?.toInt(),
      (json['currencyId'] as num?)?.toInt(),
      json['currency'] as String?,
      (json['minTransferAmount'] as num?)?.toDouble(),
      (json['fundIdleTime'] as num?)?.toInt(),
      json['fundIdleUnit'] as String?,
      (json['state'] as num?)?.toInt(),
      json['contract'] as String?,
      json['icon'] as String?,
      (json['minAutoDepositAmount'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$AutoDepositListToJson(AutoDepositList instance) =>
    <String, dynamic>{
      'id': instance.id,
      'currencyId': instance.currencyId,
      'currency': instance.currency,
      'minTransferAmount': instance.minTransferAmount,
      'fundIdleTime': instance.fundIdleTime,
      'fundIdleUnit': instance.fundIdleUnit,
      'state': instance.state,
      'contract': instance.contract,
      'icon': instance.icon,
      'minAutoDepositAmount': instance.minAutoDepositAmount,
    };
