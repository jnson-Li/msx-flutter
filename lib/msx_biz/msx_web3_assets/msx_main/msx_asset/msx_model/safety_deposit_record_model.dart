
import 'package:json_annotation/json_annotation.dart';
part 'msx_safety_deposit_record_model.g.dart';

@JsonSerializable()
class SafetyDepositRecordModel{
  int? totalCount;
  int? pageCount;
  List<SafetyDepositRecordList>? items;

  SafetyDepositRecordModel(
      this.pageCount,
      this.items,
      this.totalCount
      );

  factory SafetyDepositRecordModel.fromJson(Map<String, dynamic> json) => _$SafetyDepositRecordModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyDepositRecordModelToJson(this);
}


@JsonSerializable()
class SafetyDepositRecordList{
  int? withdrawId;
  String? amount;
  String? currency;
  String? gasFee;
  int? timestamp;
  int? status;  //status 0-进行中，1-成功, 2-失败

  SafetyDepositRecordList(
      this.currency,
      this.amount,
      this.gasFee,
      this.timestamp,
      this.withdrawId,
      this.status,
      );

  factory SafetyDepositRecordList.fromJson(Map<String, dynamic> json) => _$SafetyDepositRecordListFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyDepositRecordListToJson(this);
}