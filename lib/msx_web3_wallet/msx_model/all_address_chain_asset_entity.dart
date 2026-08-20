import 'package:json_annotation/json_annotation.dart';

part 'msx_all_address_chain_asset_entity.g.dart';

@JsonSerializable()
class AllAddressChainAssetResult {
  String? address;
  List<AllAddressChainAssetResultAsset>? asset;

  AllAddressChainAssetResult({this.address, this.asset});

  factory AllAddressChainAssetResult.fromJson(Map<String, dynamic> json) => _$AllAddressChainAssetResultFromJson(json);

  Map<String, dynamic> toJson() => _$AllAddressChainAssetResultToJson(this);
}

@JsonSerializable()
class AllAddressChainAssetResultAsset {
  int? chainId;
  String? usdtAmount;

  AllAddressChainAssetResultAsset({this.usdtAmount, this.chainId});

  factory AllAddressChainAssetResultAsset.fromJson(Map<String, dynamic> json) => _$AllAddressChainAssetResultAssetFromJson(json);

  Map<String, dynamic> toJson() => _$AllAddressChainAssetResultAssetToJson(this);
}
