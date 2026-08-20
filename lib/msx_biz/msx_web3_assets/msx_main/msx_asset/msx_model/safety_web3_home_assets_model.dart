import 'package:json_annotation/json_annotation.dart';

part 'msx_safety_web3_home_assets_model.g.dart';

@JsonSerializable()
class SafetyWeb3HomeAssetsModel {
  String? total_usdt_amount;
  List<SafetyWeb3HomeListData>? list;

  SafetyWeb3HomeAssetsModel(
    this.total_usdt_amount,
    this.list,
  );

  factory SafetyWeb3HomeAssetsModel.fromJson(Map<String, dynamic> json) => _$SafetyWeb3HomeAssetsModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyWeb3HomeAssetsModelToJson(this);
}

@JsonSerializable()
class SafetyWeb3HomeListData {
  String? amount;
  int? chain_id;
  String? contract_address;
  String? icon;
  String? name;
  String? symbol;
  int? token_decimal;
  String? usdt_amount;
  String? usdt_price;

  SafetyWeb3HomeListData(
      this.name,
      this.symbol,
      this.icon,
      this.amount,
      this.chain_id,
      this.contract_address,
      this.token_decimal,
      this.usdt_amount,
      this.usdt_price);

  factory SafetyWeb3HomeListData.fromJson(Map<String, dynamic> json) => _$SafetyWeb3HomeListDataFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyWeb3HomeListDataToJson(this);
}
