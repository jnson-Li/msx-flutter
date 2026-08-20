import 'package:json_annotation/json_annotation.dart';
import 'package:jc_annotation/annotation/db/table.dart';
import 'package:jc_annotation/annotation/db/column.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_base_entity.dart';

part 'msx_user_entity.g.dart';

part 'msx_user_entity.sql.dart';

@JsonSerializable()
@HTable(name: 't_User')
class UserEntity extends MSXBaseEntity {
  @HColumnInfo(name: "a")
  String type = '';
  @HColumnInfo(name: "b")
  String mnemonic = '';
  @HColumnInfo(name: "c")
  String userId = '';
  @HColumnInfo(name: "u")
  String data = '';
  @HColumnInfo(name: "d")
  String name = '';

  UserEntity({this.type = "main", this.mnemonic = "", required this.userId, this.data = "", int? id, this.name = ""})
      : super(id: id);

  factory UserEntity.fromJson(Map<String, dynamic> json) => _$UserEntityFromJson(json);

  @override
  Map<String, dynamic> toJson() => _$UserEntityToJson(this);
}
