import 'package:json_annotation/json_annotation.dart';

part 'msx_web3_token_meta_model.g.dart';

@JsonSerializable()
class TokenMetaModel {
  @JsonKey(defaultValue: "")
  final String name;
  @JsonKey(defaultValue: "")
  final String address;
  @JsonKey(defaultValue: "")
  final String symbol;
  @JsonKey(defaultValue: 18)
  final int decimals;
  final String? logo;
  @JsonKey(defaultValue: 1)
  final int chainId;

  TokenMetaModel(
      {required this.name,
        required this.symbol,
        required this.address,
        required this.decimals,
        required this.chainId,
        this.logo
        });

  factory TokenMetaModel.fromJson(Map<String, dynamic> json) =>
      _$TokenMetaModelFromJson(json);

  Map<String, dynamic> toJson() => _$TokenMetaModelToJson(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is TokenMetaModel &&
        other.address == address && other.chainId == chainId;
  }

  @override
  int get hashCode => address.hashCode & chainId.hashCode;
}