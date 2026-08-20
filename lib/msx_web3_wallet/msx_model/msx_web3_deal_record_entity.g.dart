// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_deal_record_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Web3DealRecordData _$Web3DealRecordDataFromJson(Map<String, dynamic> json) =>
    Web3DealRecordData(
      cursor: json['cursor'] as String?,
      list: (json['list'] as List<dynamic>?)
          ?.map(
              (e) => Web3DealRecordDataList.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$Web3DealRecordDataToJson(Web3DealRecordData instance) =>
    <String, dynamic>{
      'cursor': instance.cursor,
      'list': instance.list,
    };

Web3DealRecordDataList _$Web3DealRecordDataListFromJson(
        Map<String, dynamic> json) =>
    Web3DealRecordDataList(
      txTime: (json['txTime'] as num?)?.toInt(),
      chainId: (json['chainId'] as num?)?.toInt(),
      amount: json['amount'] as String?,
      icon: json['icon'] as String?,
      toAddress: json['toAddress'] as String?,
      fromAddress: json['fromAddress'] as String?,
      txHash: json['txHash'] as String?,
      txType: (json['txType'] as num?)?.toInt(),
      status: json['status'] as String?,
      tokenSymbol: json['tokenSymbol'] as String?,
      tokenAddress: json['tokenAddress'] as String?,
      txFee: json['txFee'] as String?,
    );

Map<String, dynamic> _$Web3DealRecordDataListToJson(
        Web3DealRecordDataList instance) =>
    <String, dynamic>{
      'txTime': instance.txTime,
      'icon': instance.icon,
      'chainId': instance.chainId,
      'txType': instance.txType,
      'txHash': instance.txHash,
      'fromAddress': instance.fromAddress,
      'toAddress': instance.toAddress,
      'tokenSymbol': instance.tokenSymbol,
      'tokenAddress': instance.tokenAddress,
      'amount': instance.amount,
      'status': instance.status,
      'txFee': instance.txFee,
    };
