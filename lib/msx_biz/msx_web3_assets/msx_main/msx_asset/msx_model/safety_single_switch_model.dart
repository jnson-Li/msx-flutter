import 'package:json_annotation/json_annotation.dart';
part 'msx_safety_single_switch_model.g.dart';

@JsonSerializable()

class SafetySingleSwitchModel{
  final bool? result;
  final int? autoTransfer;

  SafetySingleSwitchModel({
    required this.result,
    required this.autoTransfer,
});
  factory SafetySingleSwitchModel.fromJson(Map<String, dynamic> json) => _$SafetySingleSwitchModelFromJson(json);

  Map<String, dynamic> toJson() => _$SafetySingleSwitchModelToJson(this);
}