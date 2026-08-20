import 'package:json_annotation/json_annotation.dart';
part 'msx_safety_coin_list_model.g.dart';

@JsonSerializable()
class SafetyCoinListModel{
  int? currencyId;
  String? currency;
  int? chainId;
  String? chain;
  String? contract;//代币合约信息
  int? depositWithdrawEnabled;//是否开启保险库钱包充提, 0:关闭,1:开启 (NO, YES)
  int? displayEnabled;//是否展示, 0:不展示,1:展示 (NO, YES)

  SafetyCoinListModel(
      this.currencyId,
      this.currency,
      this.chainId,
      this.chain,
      this.contract,
      this.depositWithdrawEnabled,
      this.displayEnabled,
      );

  factory SafetyCoinListModel.fromJson(Map<String, dynamic> json) => _$SafetyCoinListModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyCoinListModelToJson(this);
}