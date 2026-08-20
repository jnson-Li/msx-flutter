import 'package:json_annotation/json_annotation.dart';
part 'msx_web3_new_home_hide_asset_entity.g.dart';

@JsonSerializable()
class Web3NewHomeHideAssetEntity {
  int chainId;
  String address;
  bool lowValueHide;
  bool highRiskHide;

	Web3NewHomeHideAssetEntity({
    this.chainId = 0,
    this.address = '',
    this.lowValueHide = false,
    this.highRiskHide = false,
});

	factory Web3NewHomeHideAssetEntity.fromJson(Map<String, dynamic> json) => _$Web3NewHomeHideAssetEntityFromJson(json);

	Map<String, dynamic> toJson() => _$Web3NewHomeHideAssetEntityToJson(this);
}
