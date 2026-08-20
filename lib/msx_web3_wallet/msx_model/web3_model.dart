import 'package:json_annotation/json_annotation.dart';
part 'msx_web3_model.g.dart';

//flutter packages pub run build_runner build --delete-conflicting-outputs
@JsonSerializable()
class ChainModel {
  final String name;

  final String logoUrl;

  final String chainCode;

  final String chainId;

  final String nodeUrl;

  ChainModel(
      {required this.name,
      required this.logoUrl,
      required this.chainCode,
      required this.nodeUrl,
      required this.chainId});

  factory ChainModel.fromJson(Map<String, dynamic> json) =>
      _$ChainModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChainModelToJson(this);
}

@JsonSerializable()
class TokenModel {
  @JsonKey(defaultValue: "")
  final String tokenName;
  @JsonKey(defaultValue: "")
  final String tokenAddress;
  @JsonKey(defaultValue: "")
  final String symbol;
  @JsonKey(defaultValue: "")
  final String tokenBalance;
  @JsonKey(defaultValue: "")
  final String tokenOriginBalance;
  @JsonKey(defaultValue: 18)
  final int tokenDecimal;
  final String? icon;
  final String? tokenPrice;

  TokenModel(
      {required this.tokenAddress,
      required this.symbol,
      required this.tokenName,
      required this.tokenBalance,
      required this.tokenOriginBalance,
      required this.tokenDecimal,
      this.icon,
      this.tokenPrice});

  factory TokenModel.fromJson(Map<String, dynamic> json) =>
      _$TokenModelFromJson(json);

  Map<String, dynamic> toJson() => _$TokenModelToJson(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is TokenModel &&
        other.tokenAddress.toLowerCase() == tokenAddress.toLowerCase();
  }

  @override
  int get hashCode => tokenAddress.toLowerCase().hashCode;
}

@JsonSerializable()
class BalanceModel {
  @JsonKey(defaultValue: "")
  final String walletAddress;
  @JsonKey(defaultValue: "")
  final String chainId;

  final List<TokenModel> assetDetail;

  BalanceModel(
      {required this.walletAddress,
      required this.chainId,
      required this.assetDetail});

  factory BalanceModel.fromJson(Map<String, dynamic> json) =>
      _$BalanceModelFromJson(json);

  Map<String, dynamic> toJson() => _$BalanceModelToJson(this);
}

@JsonSerializable()
class TxAmount {
  final String? address;
  final String? amount;

  TxAmount({required this.address, required this.amount});

  factory TxAmount.fromJson(Map<String, dynamic> json) =>
      _$TxAmountFromJson(json);

  Map<String, dynamic> toJson() => _$TxAmountToJson(this);
}

@JsonSerializable()
class TxTransaction {
  final String? id; //用于分页
  final int? chainId;
  final String? txHash;
  final String? methodId;
  final String? txTime;
  @JsonKey(defaultValue: "")
  final String tokenAddress;
  final String? amount;
  final String? symbol;
  final String? txFee;
  final String? txStatus;
  @JsonKey(defaultValue: "pending")
  final String txType; //success 成功、fail 失败、pending 等待确认
  final TxAmount? from;
  final TxAmount? to;

  TxTransaction(
      {required this.id,
      required this.chainId,
      required this.txHash,
      required this.methodId,
      required this.txTime,
      required this.tokenAddress,
      this.amount,
      this.symbol,
      this.txFee,
      this.txStatus,
      required this.txType,
      required this.from,
      required this.to});

  factory TxTransaction.fromJson(Map<String, dynamic> json) =>
      _$TxTransactionFromJson(json);

  Map<String, dynamic> toJson() => _$TxTransactionToJson(this);
}

@JsonSerializable()
class TxModel {
  final int? page;

  final List<TxTransaction> transactionList;

  TxModel({required this.page, required this.transactionList});

  factory TxModel.fromJson(Map<String, dynamic> json) =>
      _$TxModelFromJson(json);

  Map<String, dynamic> toJson() => _$TxModelToJson(this);
}

@JsonSerializable()
class TotalAssetModel {
  final String totalUsd;

  TotalAssetModel({required this.totalUsd});

  factory TotalAssetModel.fromJson(Map<String, dynamic> json) =>
      _$TotalAssetModelFromJson(json);

  Map<String, dynamic> toJson() => _$TotalAssetModelToJson(this);
}

@JsonSerializable()
class DappInfoModel {
  String? logo;
  String? name;
  String? url;
  String? intro;
  String? socialMedia;

  DappInfoModel({this.logo, this.name, this.url, this.intro, this.socialMedia});

  factory DappInfoModel.fromJson(Map<String, dynamic> json) =>
      _$DappInfoModelFromJson(json);

  Map<String, dynamic> toJson() => _$DappInfoModelToJson(this);
}

@JsonSerializable()
class CommonTokenModel {
  @JsonKey(defaultValue: "", name: "name")
  final String tokenName;
  @JsonKey(defaultValue: "", name: "contractAddress")
  final String tokenAddress;
  @JsonKey(defaultValue: "")
  final String symbol;
  @JsonKey(defaultValue: 18, name: "decimal")
  final int tokenDecimal;
  final String? icon;
  final int chainId;
  final int weight;

  CommonTokenModel(
      {required this.tokenAddress,
      required this.symbol,
      required this.tokenName,
      required this.tokenDecimal,
      required this.chainId,
      required this.weight,
      this.icon});

  factory CommonTokenModel.fromJson(Map<String, dynamic> json) =>
      _$CommonTokenModelFromJson(json);

  Map<String, dynamic> toJson() => _$CommonTokenModelToJson(this);
}

@JsonSerializable()
class AddressReqModel {
  @JsonKey(name: "address")
  final String address;
  @JsonKey(name: "chainId")
  final String chainId;

  AddressReqModel({
    required this.address,
    required this.chainId,
  });

  factory AddressReqModel.fromJson(Map<String, dynamic> json) =>
      _$AddressReqModelFromJson(json);

  Map<String, dynamic> toJson() => _$AddressReqModelToJson(this);
}
