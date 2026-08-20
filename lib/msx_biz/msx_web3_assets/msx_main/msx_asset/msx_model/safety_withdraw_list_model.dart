import 'package:json_annotation/json_annotation.dart';

part 'msx_safety_withdraw_list_model.g.dart';

@JsonSerializable()
class SafetyWithdrawListModel {
  int? page;
  int? page_size;
  int? total;
  List<SafetyWithdrawListItemModel>? list;

  SafetyWithdrawListModel({this.page, this.page_size, this.total,this.list});

  factory SafetyWithdrawListModel.fromJson(Map<String, dynamic> json) => _$SafetyWithdrawListModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyWithdrawListModelToJson(this);
}
@JsonSerializable()
class SafetyWithdrawListItemModel {
  String? amount;
  int? chain_id;
  String? from_address;
  String? status;
  String? to_address;
  String? token_address;
  String? token_icon;
  String? token_name;
  String? token_symbol;
  String? tx_fee;
  String? tx_hash;
  int? tx_time;
  String? type;
  int? token_decimal;

  SafetyWithdrawListItemModel(
      {this.amount,
      this.chain_id,
      this.from_address,
      this.status,
      this.to_address,
      this.token_address,
      this.token_icon,
      this.token_name,
      this.token_symbol,
      this.tx_fee,
      this.tx_hash,
      this.tx_time,
        this.token_decimal,
      this.type});

  factory SafetyWithdrawListItemModel.fromJson(Map<String, dynamic> json) => _$SafetyWithdrawListItemModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyWithdrawListItemModelToJson(this);
}
