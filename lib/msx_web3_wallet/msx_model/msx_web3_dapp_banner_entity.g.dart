// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'web3_dapp_banner_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Web3Banner _$Web3BannerFromJson(Map<String, dynamic> json) => Web3Banner(
      img: json['image'] as String?,
      url: json['url'] as String?,
      name: json['name'] as String?,
      beginTime: (json['beginTime'] as num?)?.toInt(),
      endTime: (json['endTime'] as num?)?.toInt(),
      weight: (json['weight'] as num?)?.toInt(),
    );

Map<String, dynamic> _$Web3BannerToJson(Web3Banner instance) =>
    <String, dynamic>{
      'image': instance.img,
      'url': instance.url,
      'name': instance.name,
      'beginTime': instance.beginTime,
      'endTime': instance.endTime,
      'weight': instance.weight,
    };
