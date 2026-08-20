import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_token_model.g.dart';

@JsonSerializable()
class SwapTokenModel {
  final String? decimals;
  final String? contractAddress;
  final String? logoUrl;
  final String? name;
  final String? symbol;
  final String? price;
  final String? balance;
  final String? fee;
  final String? usdtAmount;
  SwapTokenModel({
    this.decimals,
    this.contractAddress,
    this.logoUrl,
    this.name,
    this.symbol,
    this.price,
    this.balance,
    this.fee,
    this.usdtAmount,
  });

  factory SwapTokenModel.fromJson(Map<String, dynamic> json) =>
      _$SwapTokenModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapTokenModelToJson(this);

  copyWith({
    String? decimals,
    String? contractAddress,
    String? logoUrl,
    String? name,
    String? symbol,
    String? price,
    String? balance,
    String? fee,
    String? usdtAmount,
  }) {
    return SwapTokenModel(
      decimals: decimals ?? this.decimals,
      contractAddress: contractAddress ?? this.contractAddress,
      logoUrl: logoUrl ?? this.logoUrl,
      name: name ?? this.name,
      symbol: symbol ?? this.symbol,
      price: price ?? this.price,
      balance: balance ?? this.balance,
      fee: fee ?? this.fee,
      usdtAmount: usdtAmount ?? this.usdtAmount,
    );
  }
}
