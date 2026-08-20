// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_symbol_limit_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserSymbolLimitModel _$UserSymbolLimitModelFromJson(
        Map<String, dynamic> json) =>
    UserSymbolLimitModel(
      (json['symbolId'] as num?)?.toInt(),
      json['allowedDisallowed'] as String?,
      json['countryIds'] as String?,
      (json['visibleStatus'] as num?)?.toInt(),
      json['symbol'] as String?,
    );

Map<String, dynamic> _$UserSymbolLimitModelToJson(
        UserSymbolLimitModel instance) =>
    <String, dynamic>{
      'symbolId': instance.symbolId,
      'allowedDisallowed': instance.allowedDisallowed,
      'countryIds': instance.countryIds,
      'visibleStatus': instance.visibleStatus,
      'symbol': instance.symbol,
    };
