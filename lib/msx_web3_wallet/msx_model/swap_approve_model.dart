import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_approve_model.g.dart';

@JsonSerializable()
class SwapApproveModel {
  final String? data;
  final String? dexContractAddress;
  final String? gasLimit;
  final String? gasPrice;
  final String? allowance;
  SwapApproveModel({
    this.data,
    this.dexContractAddress,
    this.gasLimit,
    this.gasPrice,
    this.allowance,
  });

  factory SwapApproveModel.fromJson(Map<String, dynamic> json) =>
      _$SwapApproveModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapApproveModelToJson(this);
}
