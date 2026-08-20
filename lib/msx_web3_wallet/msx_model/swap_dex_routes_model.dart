import 'package:json_annotation/json_annotation.dart';
part 'msx_swap_dex_routes_model.g.dart';

@JsonSerializable()
class SwapDexRoutesModel {
  final String? chainId;
  final String? fromTokenAmount;
  final String? toTokenAmount;
  final String? tradeFee;
  final String? estimateGasFee;
  final String? router;
  final String? routerPercent;
  final String? priceImpactPercentage;
  final SwapDexRoutesTokenModel? fromToken;
  final SwapDexRoutesTokenModel? toToken;
  SwapDexRoutesModel({
    this.chainId,
    this.fromTokenAmount,
    this.toTokenAmount,
    this.tradeFee,
    this.estimateGasFee,
    this.router,
    this.routerPercent,
    this.priceImpactPercentage,
    this.fromToken,
    this.toToken,
  });

  factory SwapDexRoutesModel.fromJson(Map<String, dynamic> json) =>
      _$SwapDexRoutesModelFromJson(json);

  Map<String, dynamic> toJson() => _$SwapDexRoutesModelToJson(this);
}

@JsonSerializable()
class SwapDexRoutesTokenModel {
  final String? decimal;
  final bool? isHoneyPot;
  final String? taxRate;
  final String? tokenContractAddress;
  final String? tokenSymbol;
  final String? tokenUnitPrice;
  SwapDexRoutesTokenModel({
    this.decimal,
    this.isHoneyPot,
    this.taxRate,
    this.tokenContractAddress,
    this.tokenSymbol,
    this.tokenUnitPrice,
  });

  factory SwapDexRoutesTokenModel.fromJson(Map<String, dynamic> json) =>
      _$SwapDexRoutesTokenModelFromJson(json);
  Map<String, dynamic> toJson() => _$SwapDexRoutesTokenModelToJson(this);
}
