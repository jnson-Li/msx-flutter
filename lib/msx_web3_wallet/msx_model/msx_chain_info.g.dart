// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chain_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChainInfo _$ChainInfoFromJson(Map<String, dynamic> json) => ChainInfo(
      name: json['name'] as String,
      symbol: json['symbol'] as String,
      chain: json['chain'] as String,
      decimal: (json['decimal'] as num).toInt(),
      chainId: (json['chainId'] as num).toInt(),
      coinTypeForBip32: (json['coinTypeForBip32'] as num).toInt(),
      chainType: $enumDecode(_$ChainTypeEnumMap, json['chainType']),
      useEip1559: json['useEip1559'] as bool,
      switchOn: json['switchOn'] as bool,
      tokenProtocol: json['tokenProtocol'] as String,
      browser: json['browser'] as String,
      icon: json['icon'] as String,
      rpcList:
          (json['rpcList'] as List<dynamic>).map((e) => e as String).toList(),
      minimumGasPrice: BigInt.parse(json['minimumGasPrice'] as String),
      swapOn: json['swapOn'] as bool? ?? false,
      listChainId: json['listChainId'] as String?,
    );

Map<String, dynamic> _$ChainInfoToJson(ChainInfo instance) => <String, dynamic>{
      'name': instance.name,
      'symbol': instance.symbol,
      'decimal': instance.decimal,
      'chain': instance.chain,
      'chainId': instance.chainId,
      'coinTypeForBip32': instance.coinTypeForBip32,
      'chainType': _$ChainTypeEnumMap[instance.chainType]!,
      'useEip1559': instance.useEip1559,
      'switchOn': instance.switchOn,
      'tokenProtocol': instance.tokenProtocol,
      'browser': instance.browser,
      'icon': instance.icon,
      'rpcList': instance.rpcList,
      'minimumGasPrice': instance.minimumGasPrice.toString(),
      'listChainId': instance.listChainId,
      'swapOn': instance.swapOn,
    };

const _$ChainTypeEnumMap = {
  MSXChainType.evm: 'evm',
  MSXChainType.sol: 'sol',
  MSXChainType.tron: 'tron',
};
