// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'safety_withdraw_list_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyWithdrawListModel _$SafetyWithdrawListModelFromJson(
        Map<String, dynamic> json) =>
    SafetyWithdrawListModel(
      page: (json['page'] as num?)?.toInt(),
      page_size: (json['page_size'] as num?)?.toInt(),
      total: (json['total'] as num?)?.toInt(),
      list: (json['list'] as List<dynamic>?)
          ?.map((e) =>
              SafetyWithdrawListItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$SafetyWithdrawListModelToJson(
        SafetyWithdrawListModel instance) =>
    <String, dynamic>{
      'page': instance.page,
      'page_size': instance.page_size,
      'total': instance.total,
      'list': instance.list,
    };

SafetyWithdrawListItemModel _$SafetyWithdrawListItemModelFromJson(
        Map<String, dynamic> json) =>
    SafetyWithdrawListItemModel(
      amount: json['amount'] as String?,
      chain_id: (json['chain_id'] as num?)?.toInt(),
      from_address: json['from_address'] as String?,
      status: json['status'] as String?,
      to_address: json['to_address'] as String?,
      token_address: json['token_address'] as String?,
      token_icon: json['token_icon'] as String?,
      token_name: json['token_name'] as String?,
      token_symbol: json['token_symbol'] as String?,
      tx_fee: json['tx_fee'] as String?,
      tx_hash: json['tx_hash'] as String?,
      tx_time: (json['tx_time'] as num?)?.toInt(),
      token_decimal: (json['token_decimal'] as num?)?.toInt(),
      type: json['type'] as String?,
    );

Map<String, dynamic> _$SafetyWithdrawListItemModelToJson(
        SafetyWithdrawListItemModel instance) =>
    <String, dynamic>{
      'amount': instance.amount,
      'chain_id': instance.chain_id,
      'from_address': instance.from_address,
      'status': instance.status,
      'to_address': instance.to_address,
      'token_address': instance.token_address,
      'token_icon': instance.token_icon,
      'token_name': instance.token_name,
      'token_symbol': instance.token_symbol,
      'tx_fee': instance.tx_fee,
      'tx_hash': instance.tx_hash,
      'tx_time': instance.tx_time,
      'type': instance.type,
      'token_decimal': instance.token_decimal,
    };
