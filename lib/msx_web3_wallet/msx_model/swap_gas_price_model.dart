import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_gas_price_model.g.dart';

@JsonSerializable()
class SwapGasPriceModel {
  final String? slowGasPrice;
  final String? normalGasPrice;
  final String? fastGasPrice;

  SwapGasPriceModel({
    this.slowGasPrice,
    this.normalGasPrice,
    this.fastGasPrice,
  });

  factory SwapGasPriceModel.fromJson(Map<String, dynamic> json) =>
      _$SwapGasPriceModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapGasPriceModelToJson(this);
}
