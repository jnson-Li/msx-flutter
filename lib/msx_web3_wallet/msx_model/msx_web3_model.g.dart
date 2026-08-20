// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChainModel _$ChainModelFromJson(Map<String, dynamic> json) => ChainModel(
      name: json['name'] as String,
      logoUrl: json['logoUrl'] as String,
      chainCode: json['chainCode'] as String,
      nodeUrl: json['nodeUrl'] as String,
      chainId: json['chainId'] as String,
    );

Map<String, dynamic> _$ChainModelToJson(ChainModel instance) =>
    <String, dynamic>{
      'name': instance.name,
      'logoUrl': instance.logoUrl,
      'chainCode': instance.chainCode,
      'chainId': instance.chainId,
      'nodeUrl': instance.nodeUrl,
    };

TokenModel _$TokenModelFromJson(Map<String, dynamic> json) => TokenModel(
      tokenAddress: json['tokenAddress'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      tokenName: json['tokenName'] as String? ?? '',
      tokenBalance: json['tokenBalance'] as String? ?? '',
      tokenOriginBalance: json['tokenOriginBalance'] as String? ?? '',
      tokenDecimal: (json['tokenDecimal'] as num?)?.toInt() ?? 18,
      icon: json['icon'] as String?,
      tokenPrice: json['tokenPrice'] as String?,
    );

Map<String, dynamic> _$TokenModelToJson(TokenModel instance) =>
    <String, dynamic>{
      'tokenName': instance.tokenName,
      'tokenAddress': instance.tokenAddress,
      'symbol': instance.symbol,
      'tokenBalance': instance.tokenBalance,
      'tokenOriginBalance': instance.tokenOriginBalance,
      'tokenDecimal': instance.tokenDecimal,
      'icon': instance.icon,
      'tokenPrice': instance.tokenPrice,
    };

BalanceModel _$BalanceModelFromJson(Map<String, dynamic> json) => BalanceModel(
      walletAddress: json['walletAddress'] as String? ?? '',
      chainId: json['chainId'] as String? ?? '',
      assetDetail: (json['assetDetail'] as List<dynamic>)
          .map((e) => TokenModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$BalanceModelToJson(BalanceModel instance) =>
    <String, dynamic>{
      'walletAddress': instance.walletAddress,
      'chainId': instance.chainId,
      'assetDetail': instance.assetDetail,
    };

TxAmount _$TxAmountFromJson(Map<String, dynamic> json) => TxAmount(
      address: json['address'] as String?,
      amount: json['amount'] as String?,
    );

Map<String, dynamic> _$TxAmountToJson(TxAmount instance) => <String, dynamic>{
      'address': instance.address,
      'amount': instance.amount,
    };

TxTransaction _$TxTransactionFromJson(Map<String, dynamic> json) =>
    TxTransaction(
      id: json['id'] as String?,
      chainId: (json['chainId'] as num?)?.toInt(),
      txHash: json['txHash'] as String?,
      methodId: json['methodId'] as String?,
      txTime: json['txTime'] as String?,
      tokenAddress: json['tokenAddress'] as String? ?? '',
      amount: json['amount'] as String?,
      symbol: json['symbol'] as String?,
      txFee: json['txFee'] as String?,
      txStatus: json['txStatus'] as String?,
      txType: json['txType'] as String? ?? 'pending',
      from: json['from'] == null
          ? null
          : TxAmount.fromJson(json['from'] as Map<String, dynamic>),
      to: json['to'] == null
          ? null
          : TxAmount.fromJson(json['to'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$TxTransactionToJson(TxTransaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'chainId': instance.chainId,
      'txHash': instance.txHash,
      'methodId': instance.methodId,
      'txTime': instance.txTime,
      'tokenAddress': instance.tokenAddress,
      'amount': instance.amount,
      'symbol': instance.symbol,
      'txFee': instance.txFee,
      'txStatus': instance.txStatus,
      'txType': instance.txType,
      'from': instance.from,
      'to': instance.to,
    };

TxModel _$TxModelFromJson(Map<String, dynamic> json) => TxModel(
      page: (json['page'] as num?)?.toInt(),
      transactionList: (json['transactionList'] as List<dynamic>)
          .map((e) => TxTransaction.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$TxModelToJson(TxModel instance) => <String, dynamic>{
      'page': instance.page,
      'transactionList': instance.transactionList,
    };

TotalAssetModel _$TotalAssetModelFromJson(Map<String, dynamic> json) =>
    TotalAssetModel(
      totalUsd: json['totalUsd'] as String,
    );

Map<String, dynamic> _$TotalAssetModelToJson(TotalAssetModel instance) =>
    <String, dynamic>{
      'totalUsd': instance.totalUsd,
    };

DappInfoModel _$DappInfoModelFromJson(Map<String, dynamic> json) =>
    DappInfoModel(
      logo: json['logo'] as String?,
      name: json['name'] as String?,
      url: json['url'] as String?,
      intro: json['intro'] as String?,
      socialMedia: json['socialMedia'] as String?,
    );

Map<String, dynamic> _$DappInfoModelToJson(DappInfoModel instance) =>
    <String, dynamic>{
      'logo': instance.logo,
      'name': instance.name,
      'url': instance.url,
      'intro': instance.intro,
      'socialMedia': instance.socialMedia,
    };

CommonTokenModel _$CommonTokenModelFromJson(Map<String, dynamic> json) =>
    CommonTokenModel(
      tokenAddress: json['contractAddress'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      tokenName: json['name'] as String? ?? '',
      tokenDecimal: (json['decimal'] as num?)?.toInt() ?? 18,
      chainId: (json['chainId'] as num).toInt(),
      weight: (json['weight'] as num).toInt(),
      icon: json['icon'] as String?,
    );

Map<String, dynamic> _$CommonTokenModelToJson(CommonTokenModel instance) =>
    <String, dynamic>{
      'name': instance.tokenName,
      'contractAddress': instance.tokenAddress,
      'symbol': instance.symbol,
      'decimal': instance.tokenDecimal,
      'icon': instance.icon,
      'chainId': instance.chainId,
      'weight': instance.weight,
    };

AddressReqModel _$AddressReqModelFromJson(Map<String, dynamic> json) =>
    AddressReqModel(
      address: json['address'] as String,
      chainId: json['chainId'] as String,
    );

Map<String, dynamic> _$AddressReqModelToJson(AddressReqModel instance) =>
    <String, dynamic>{
      'address': instance.address,
      'chainId': instance.chainId,
    };
