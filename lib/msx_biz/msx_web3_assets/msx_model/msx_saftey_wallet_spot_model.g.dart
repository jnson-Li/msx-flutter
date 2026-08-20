// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saftey_wallet_spot_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SafetyWalletInfo _$SafetyWalletInfoFromJson(Map<String, dynamic> json) =>
    SafetyWalletInfo(
      userId: (json['userId'] as num).toInt(),
      openStatus: (json['openStatus'] as num).toInt(),
      bindStatus: (json['bindStatus'] as num).toInt(),
      address: json['address'] as String,
      enable: json['enable'] as bool,
      id: (json['id'] as num?)?.toInt(),
      autoTransfer: (json['autoTransfer'] as num?)?.toInt(),
      gasMode: (json['gasMode'] as num?)?.toInt(),
      minGasFee: (json['minGasFee'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$SafetyWalletInfoToJson(SafetyWalletInfo instance) =>
    <String, dynamic>{
      'userId': instance.userId,
      'openStatus': instance.openStatus,
      'bindStatus': instance.bindStatus,
      'address': instance.address,
      'gasMode': instance.gasMode,
      'enable': instance.enable,
      'minGasFee': instance.minGasFee,
      'id': instance.id,
      'autoTransfer': instance.autoTransfer,
    };

SafetyWalletCurrency _$SafetyWalletCurrencyFromJson(
        Map<String, dynamic> json) =>
    SafetyWalletCurrency(
      id: (json['id'] as num).toInt(),
      currencyId: (json['currencyId'] as num).toInt(),
      currency: json['currency'] as String,
      chainId: (json['chainId'] as num).toInt(),
      chain: json['chain'] as String,
      contract: json['contract'] as String,
      depositWithdrawEnabled: (json['depositWithdrawEnabled'] as num).toInt(),
      displayEnabled: (json['displayEnabled'] as num).toInt(),
      depositMinAmount: json['depositMinAmount'] as String,
      withdrawMinAmount: json['withdrawMinAmount'] as String,
      withdrawPrecision: (json['withdrawPrecision'] as num).toInt(),
      depositStatus: (json['depositStatus'] as num).toInt(),
      withdrawStatus: (json['withdrawStatus'] as num).toInt(),
      relationDepositStatus: (json['relationDepositStatus'] as num).toInt(),
      relationWithdrawStatus: (json['relationWithdrawStatus'] as num).toInt(),
    );

Map<String, dynamic> _$SafetyWalletCurrencyToJson(
        SafetyWalletCurrency instance) =>
    <String, dynamic>{
      'id': instance.id,
      'currencyId': instance.currencyId,
      'currency': instance.currency,
      'chainId': instance.chainId,
      'chain': instance.chain,
      'contract': instance.contract,
      'depositWithdrawEnabled': instance.depositWithdrawEnabled,
      'displayEnabled': instance.displayEnabled,
      'depositMinAmount': instance.depositMinAmount,
      'withdrawMinAmount': instance.withdrawMinAmount,
      'withdrawPrecision': instance.withdrawPrecision,
      'depositStatus': instance.depositStatus,
      'withdrawStatus': instance.withdrawStatus,
      'relationDepositStatus': instance.relationDepositStatus,
      'relationWithdrawStatus': instance.relationWithdrawStatus,
    };
