import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_token_pair_model.g.dart';

@JsonSerializable()
class MSXSwapTokenPairModel {
  final String? address;
  final String? token0;
  final String? token0Name;
  final String? token0Symbol;
  final String? token0Decimal;
  final String? token1;
  final String? token1Name;
  final String? token1Symbol;
  final String? token1Decimal;

  MSXSwapTokenPairModel({
    this.address,
    this.token0,
    this.token0Name,
    this.token0Symbol,
    this.token0Decimal,
    this.token1,
    this.token1Name,
    this.token1Symbol,
    this.token1Decimal,
  });

  factory MSXSwapTokenPairModel.fromJson(Map<String, dynamic> json) =>
      _$MSXSwapTokenPairModelFromJson(json);

  Map<String, dynamic> toJson() => _$MSXSwapTokenPairModelToJson(this);
}
