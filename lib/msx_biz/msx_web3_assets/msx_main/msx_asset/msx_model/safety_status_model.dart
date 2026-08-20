import 'package:json_annotation/json_annotation.dart';
part 'msx_safety_status_model.g.dart';

@JsonSerializable()
class SafetyStatusModel {
  int? userId;
  int? openStatus; //保险库钱包开启状态枚举 0-未开启 1-已开启 2-已停用 (0: CLOSED, 1: OPENED, 2: DISABLED)
  int? bindStatus; //绑定保险库钱包的状态枚举 0-未绑定 1-已绑定 2-已解绑 (0: UNBOUND, 1: BOUND, 2: UNBINDED)
  String? address; //保险库钱包地址
  int? gasMode; //现货账户充入保险库钱包时的gas费模式, 0: 公司代付, 1: 用户自付 (0: COMPANY_PAID, 1: USER_PAID)
  String? minGasFee; //充入保险库钱包的最小gas费
  String? message;

  SafetyStatusModel({
    this.userId,
    this.openStatus,
    this.bindStatus,
    this.address,
    this.gasMode,
    this.minGasFee,
    this.message,
  });

  factory SafetyStatusModel.fromJson(Map<String, dynamic> json) => _$SafetyStatusModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyStatusModelToJson(this);
}