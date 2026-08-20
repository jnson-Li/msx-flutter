// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'single_coin_deal_record_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SingleCoinDealRecordData _$SingleCoinDealRecordDataFromJson(
        Map<String, dynamic> json) =>
    SingleCoinDealRecordData(
      list: (json['list'] as List<dynamic>?)
          ?.map(
              (e) => Web3DealRecordDataList.fromJson(e as Map<String, dynamic>))
          .toList(),
      cursor: json['cursor'] as String?,
    );

Map<String, dynamic> _$SingleCoinDealRecordDataToJson(
        SingleCoinDealRecordData instance) =>
    <String, dynamic>{
      'cursor': instance.cursor,
      'list': instance.list,
    };
