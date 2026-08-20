import 'package:json_annotation/json_annotation.dart';
part 'msx_web3_dapp_banner_entity.g.dart';

@JsonSerializable()
class Web3Banner {
  @JsonKey(name:"image")
  String? img;
  String? url;
  String? name;
  int? beginTime;
  int? endTime;
  int? weight;

  Web3Banner({
    this.img,
    this.url,
    this.name,
    this.beginTime,
    this.endTime,
    this.weight
  });
  factory Web3Banner.fromJson(Map<String, dynamic> json) => _$Web3BannerFromJson(json);

  Map<String, dynamic> toJson() => _$Web3BannerToJson(this);

}