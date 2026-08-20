import 'package:json_annotation/json_annotation.dart';
part 'msx_web3_new_home_entity.g.dart';

@JsonSerializable()
class Web3NewHomeData {
	Web3NewHomeDataPriceChange? priceChange;
	List<Web3NewHomeDataPoints>? points;
	List<Web3NewHomeDataAssets>? assets;

	Web3NewHomeData({
		this.assets,
		this.points,
		this.priceChange,
});

	factory Web3NewHomeData.fromJson(Map<String, dynamic> json) => _$Web3NewHomeDataFromJson(json);

	Map<String, dynamic> toJson() => _$Web3NewHomeDataToJson(this);
}

@JsonSerializable()
class Web3NewHomeDataPriceChange {
	String? ratePercent;
	String? amount;

	Web3NewHomeDataPriceChange({
		this.ratePercent,
		this.amount
});

	factory Web3NewHomeDataPriceChange.fromJson(Map<String, dynamic> json) => _$Web3NewHomeDataPriceChangeFromJson(json);

	Map<String, dynamic> toJson() => _$Web3NewHomeDataPriceChangeToJson(this);
}

@JsonSerializable()
class Web3NewHomeDataPoints {
	int? timestamp;
	String? usdtAmount;

	Web3NewHomeDataPoints({
		this.timestamp,
		this.usdtAmount
});

	factory Web3NewHomeDataPoints.fromJson(Map<String, dynamic> json) => _$Web3NewHomeDataPointsFromJson(json);

	Map<String, dynamic> toJson() => _$Web3NewHomeDataPointsToJson(this);

}

@JsonSerializable()
class Web3NewHomeDataAssets {
	 int? chainId;
	 String? symbol;
	 String? name;
	 String? icon;
	 String? ratePercent;
	 String? contractAddress;
	 String? usdtAmount;
	 String? usdtPrice;
	 String? amount;
	 int? tokenDecimal;

	Web3NewHomeDataAssets({
		 this.chainId,
		this.symbol,
		this.name,
		this.icon,
		this.usdtAmount,
		this.amount,
		this.ratePercent,
		this.usdtPrice,
		this.tokenDecimal,
});

	 factory Web3NewHomeDataAssets.fromJson(Map<String, dynamic> json) => _$Web3NewHomeDataAssetsFromJson(json);

	 Map<String, dynamic> toJson() => _$Web3NewHomeDataAssetsToJson(this);

}