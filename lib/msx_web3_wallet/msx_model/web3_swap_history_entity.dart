import 'package:json_annotation/json_annotation.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_swap_detail_entity.dart';

part 'msx_web3_swap_history_entity.g.dart';

@JsonSerializable()
class Web3SwapHistoryEntity {
  @JsonKey(defaultValue: 0, name: "total")
  final int total;

  @JsonKey(name: "txs")
  List<Web3SwapDetailEntity>? list;

  Web3SwapHistoryEntity(
  {
    required this.total,
    this.list
  });

  factory Web3SwapHistoryEntity.fromJson(Map<String, dynamic> json) => _$Web3SwapHistoryEntityFromJson(json);

  Map<String, dynamic> toJson() => _$Web3SwapHistoryEntityToJson(this);
}