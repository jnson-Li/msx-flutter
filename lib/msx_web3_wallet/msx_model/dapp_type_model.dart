import 'package:json_annotation/json_annotation.dart';

part 'msx_dapp_type_model.g.dart';

@JsonSerializable()
class DappTypeModelData {
  final String? name;
  final int? value;

  DappTypeModelData({required this.name, required this.value});

  factory DappTypeModelData.fromJson(Map<String, dynamic> json) => _$DappTypeModelDataFromJson(json);

  Map<String, dynamic> toJson() => _$DappTypeModelDataToJson(this);
}

@JsonSerializable()
class DappTypleListModel {
  final int? id;
  final int? chainId;
  final String? name;
  final String? url;
  final String? logo;
  final String? intro;

  DappTypleListModel(
      {required this.id,
      required this.chainId,
      required this.name,
      required this.url,
      required this.logo,
      required this.intro});

  factory DappTypleListModel.fromJson(Map<String, dynamic> json) => _$DappTypleListModelFromJson(json);

  Map<String, dynamic> toJson() => _$DappTypleListModelToJson(this);
}
