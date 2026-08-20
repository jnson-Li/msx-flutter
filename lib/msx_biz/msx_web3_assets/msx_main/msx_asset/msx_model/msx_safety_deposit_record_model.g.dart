// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_deposit_record_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyDepositRecordModel _$SafetyDepositRecordModelFromJson(
        Map<String, dynamic> json) =>
    SafetyDepositRecordModel(
      (json['pageCount'] as num?)?.toInt(),
      (json['items'] as List<dynamic>?)
          ?.map((e) =>
              SafetyDepositRecordList.fromJson(e as Map<String, dynamic>))
          .toList(),
      (json['totalCount'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SafetyDepositRecordModelToJson(
        SafetyDepositRecordModel instance) =>
    <String, dynamic>{
      'totalCount': instance.totalCount,
      'pageCount': instance.pageCount,
      'items': instance.items,
    };

SafetyDepositRecordList _$SafetyDepositRecordListFromJson(
        Map<String, dynamic> json) =>
    SafetyDepositRecordList(
      json['currency'] as String?,
      json['amount'] as String?,
      json['gasFee'] as String?,
      (json['timestamp'] as num?)?.toInt(),
      (json['withdrawId'] as num?)?.toInt(),
      (json['status'] as num?)?.toInt(),
    );

Map<String, dynamic> _$SafetyDepositRecordListToJson(
        SafetyDepositRecordList instance) =>
    <String, dynamic>{
      'withdrawId': instance.withdrawId,
      'amount': instance.amount,
      'currency': instance.currency,
      'gasFee': instance.gasFee,
      'timestamp': instance.timestamp,
      'status': instance.status,
    };
