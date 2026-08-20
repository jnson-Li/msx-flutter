// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_swap_history_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Web3SwapHistoryEntity _$Web3SwapHistoryEntityFromJson(
        Map<String, dynamic> json) =>
    Web3SwapHistoryEntity(
      total: (json['total'] as num?)?.toInt() ?? 0,
      list: (json['txs'] as List<dynamic>?)
          ?.map((e) => Web3SwapDetailEntity.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$Web3SwapHistoryEntityToJson(
        Web3SwapHistoryEntity instance) =>
    <String, dynamic>{
      'total': instance.total,
      'txs': instance.list,
    };
