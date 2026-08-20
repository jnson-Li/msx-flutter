import 'package:json_annotation/json_annotation.dart';
part 'msx_safety_bind_status_model.g.dart';

@JsonSerializable()
class SafetyBindStatusModel {
  bool? success;
  String? address;
  String? message;
  int? bindStatus;

  SafetyBindStatusModel({
    this.message, this.bindStatus, this.address, this.success
  });

  factory SafetyBindStatusModel.fromJson(Map<String, dynamic> json) => _$SafetyBindStatusModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyBindStatusModelToJson(this);
}