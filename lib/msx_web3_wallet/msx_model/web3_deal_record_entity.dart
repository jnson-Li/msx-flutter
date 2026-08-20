import 'package:json_annotation/json_annotation.dart';

part 'msx_web3_deal_record_entity.g.dart';

@JsonSerializable()
class Web3DealRecordData {
	String? cursor;
	List<Web3DealRecordDataList>? list;

	Web3DealRecordData({
		this.cursor,
		this.list,
});
	factory Web3DealRecordData.fromJson(Map<String, dynamic> json) => _$Web3DealRecordDataFromJson(json);

	Map<String, dynamic> toJson() => _$Web3DealRecordDataToJson(this);

}

@JsonSerializable()
class Web3DealRecordDataList {
	int? txTime;
	String? icon;
	int? chainId;
	int? txType;
	String? txHash;
	String? fromAddress;
	String? toAddress;
	String? tokenSymbol;
	String? tokenAddress;
	String? amount;
	String? status;//状态(1 - 确认中[pending], 2 - 成功[success], 3 - 失败[fail])
	String? txFee;

	Web3DealRecordDataList({
		this.txTime,
		this.chainId,
		this.amount,
		this.icon,
		this.toAddress,
		this.fromAddress,
		this.txHash,
		this.txType,
		this.status,
		this.tokenSymbol,
		this.tokenAddress,
		this.txFee
});

	factory Web3DealRecordDataList.fromJson(Map<String, dynamic> json) => _$Web3DealRecordDataListFromJson(json);

	Map<String, dynamic> toJson() => _$Web3DealRecordDataListToJson(this);
}