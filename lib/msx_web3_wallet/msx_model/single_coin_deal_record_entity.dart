import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:json_annotation/json_annotation.dart';
part 'msx_single_coin_deal_record_entity.g.dart';

@JsonSerializable()
class SingleCoinDealRecordData {
	 String? cursor;
	 List<Web3DealRecordDataList>? list;

	SingleCoinDealRecordData({
		this.list,
		this.cursor
});

	factory SingleCoinDealRecordData.fromJson(Map<String, dynamic> json) => _$SingleCoinDealRecordDataFromJson(json);

	Map<String, dynamic> toJson() => _$SingleCoinDealRecordDataToJson(this);


}
