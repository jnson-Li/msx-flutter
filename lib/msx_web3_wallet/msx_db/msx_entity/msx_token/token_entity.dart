import 'package:json_annotation/json_annotation.dart';
import 'package:jc_annotation/annotation/db/table.dart';
import 'package:jc_annotation/annotation/db/column.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_base_entity.dart';

part 'msx_token_entity.g.dart';

part 'msx_token_entity.sql.dart';

@JsonSerializable()
@HTable(name: 't_Token')
class TokenEntity extends MSXBaseEntity {
  @HColumnInfo(name: "a")
  String chain = '';
  @HColumnInfo(name: "b")
  String address = '';
  @HColumnInfo(name: "c")
  String userId = '';
  @HColumnInfo(name: "d")
  int account = 0;
  @HColumnInfo(name: "u")
  String symbol = '';
  @HColumnInfo(name: "v")
  String decimal = '';
  @HColumnInfo(name: "x")
  String name = '';
  @HColumnInfo(name: "w")
  String data = '';

  TokenEntity(
      {required this.chain,
      required this.address,
      required this.userId,
      required this.symbol,
      required this.name,
      required this.account,
      required this.decimal,
      this.data = "",
      int? id})
      : super(id: id);

  factory TokenEntity.fromJson(Map<String, dynamic> json) => _$TokenEntityFromJson(json);

  @override
  Map<String, dynamic> toJson() => _$TokenEntityToJson(this);
}
