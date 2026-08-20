import 'package:json_annotation/json_annotation.dart';
part 'msx_auto_deposit_model.g.dart';

@JsonSerializable()
class AutoDepositModel{
  int? totalCount;
  int? pageCount;
  List<AutoDepositList>? items;

  AutoDepositModel(
      this.pageCount,
      this.items,
      this.totalCount
      );

  factory AutoDepositModel.fromJson(Map<String, dynamic> json) => _$AutoDepositModelFromJson(json);

  Map<String, dynamic> toJson() => _$AutoDepositModelToJson(this);
}

@JsonSerializable()
class AutoDepositList{
  int? id;
  int? currencyId;//币种id
  String? currency;//币种名称
  double? minTransferAmount;//最小充入金额
  int? fundIdleTime;//充入保险库钱包的闲置时间, 取值范围1-24
  String? fundIdleUnit;//充入保险库钱包的闲置时间单位
  int? state;//保险库钱包-自动充入功能-币种的开关状态, true: 开启, false: 关闭 (CLOSED, OPENED)
  String? contract;
  String? icon;
  double? minAutoDepositAmount;//自动存入最小金额

  AutoDepositList(
      this.id,
      this.currencyId,
      this.currency,
      this.minTransferAmount,
      this.fundIdleTime,
      this.fundIdleUnit,
      this.state,
      this.contract,
      this.icon,
      this.minAutoDepositAmount,
      );

  factory AutoDepositList.fromJson(Map<String, dynamic> json) => _$AutoDepositListFromJson(json);

  Map<String, dynamic> toJson() => _$AutoDepositListToJson(this);
}