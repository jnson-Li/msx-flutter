import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_exchange_model.g.dart';

@JsonSerializable()
class SwapExchangeModel {
  final SwapExchangeTxModel? tx;

  SwapExchangeModel({
    this.tx,
  });

  factory SwapExchangeModel.fromJson(Map<String, dynamic> json) =>
      _$SwapExchangeModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapExchangeModelToJson(this);
}

@JsonSerializable()
class SwapExchangeTxModel {
  final List<String>? signatureData;
  final String? toTokenAmount;
  final String? from;
  final String? to;
  final String? value;
  final String? data;
  final String? gas;
  final String? gasPrice;
  final String? maxPriorityFeePerGas;

  SwapExchangeTxModel({
    this.signatureData,
    this.toTokenAmount,
    this.from,
    this.to,
    this.value,
    this.data,
    this.gas,
    this.gasPrice,
    this.maxPriorityFeePerGas,
  });
  factory SwapExchangeTxModel.fromJson(Map<String, dynamic> json) =>
      _$SwapExchangeTxModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapExchangeTxModelToJson(this);
}
