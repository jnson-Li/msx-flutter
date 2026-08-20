// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tx_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TxEntity _$TxEntityFromJson(Map<String, dynamic> json) => TxEntity(
      senderAddress: json['a'] as String,
      toAddress: json['b'] as String,
      chainId: json['c'] as String,
      nonce: (json['d'] as num).toInt(),
      value: json['e'] as String,
      data: json['f'] as String,
      txHash: json['g'] as String,
      chain: json['h'] as String,
      txTime: json['i'] as String,
      tokenAddress: json['j'] as String,
      symbol: json['k'] as String,
      amount: json['l'] as String,
      txFee: json['m'] as String,
      decimal: json['n'] as String,
      userId: json['o'] as String,
      txType: $enumDecode(_$TxTypeEnumMap, json['p']),
      txState: $enumDecode(_$TxStateEnumMap, json['q']),
      account: (json['r'] as num).toInt(),
    )..id = (json['id'] as num?)?.toInt();

Map<String, dynamic> _$TxEntityToJson(TxEntity instance) => <String, dynamic>{
      'id': instance.id,
      'a': instance.senderAddress,
      'b': instance.toAddress,
      'c': instance.chainId,
      'd': instance.nonce,
      'e': instance.value,
      'f': instance.data,
      'g': instance.txHash,
      'h': instance.chain,
      'i': instance.txTime,
      'j': instance.tokenAddress,
      'k': instance.symbol,
      'l': instance.amount,
      'm': instance.txFee,
      'n': instance.decimal,
      'o': instance.userId,
      'p': _$TxTypeEnumMap[instance.txType]!,
      'q': _$TxStateEnumMap[instance.txState]!,
      'r': instance.account,
    };

const _$TxTypeEnumMap = {
  TxType.dApp: 'dApp',
  TxType.transfer: 'transfer',
};

const _$TxStateEnumMap = {
  TxState.pending: 'pending',
  TxState.success: 'success',
  TxState.failure: 'failure',
  TxState.missing: 'missing',
};
