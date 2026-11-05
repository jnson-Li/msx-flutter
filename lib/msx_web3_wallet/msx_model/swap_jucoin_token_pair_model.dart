import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_jucoin_token_pair_model.g.dart';

@JsonSerializable()
class SwapJucoinTokenPairModel {
  final String? address;
  final String? token0;
  final String? token0Name;
  final String? token0Symbol;
  final String? token0Decimal;
  final String? token1;
  final String? token1Name;
  final String? token1Symbol;
  final String? token1Decimal;

  SwapJucoinTokenPairModel({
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

  factory SwapJucoinTokenPairModel.fromJson(Map<String, dynamic> json) =>
      _$SwapJucoinTokenPairModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapJucoinTokenPairModelToJson(this);
}
