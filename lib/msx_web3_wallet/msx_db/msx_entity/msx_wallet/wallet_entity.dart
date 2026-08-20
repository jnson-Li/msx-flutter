import 'package:json_annotation/json_annotation.dart';
import 'package:jc_annotation/annotation/db/table.dart';
import 'package:jc_annotation/annotation/db/column.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_base_entity.dart';

part 'msx_wallet_entity.g.dart';
part 'msx_wallet_entity.sql.dart';

@JsonSerializable()
@HTable(name: 't_Wallet')
class WalletEntity extends MSXBaseEntity {
  @HColumnInfo(name: "a")
  String chainType = '';
  @HColumnInfo(name: "b")
  int account = 0;
  @HColumnInfo(name: "c")
  String source = '';
  @HColumnInfo(name: "d")
  String name = '';
  @HColumnInfo(name: "u")
  String address = '';
  @HColumnInfo(name: "w")
  String pubKey = '';
  @HColumnInfo(name: "v")
  String priKey = '';
  @HColumnInfo(name: "e")
  String solAddress = '';
  @HColumnInfo(name: "f")
  String solPubKey = '';
  @HColumnInfo(name: "g")
  String solPriKey = '';
  @HColumnInfo(name: "h")
  String tronAddress = '';
  @HColumnInfo(name: "i")
  String tronPubKey = '';
  @HColumnInfo(name: "j")
  String tronPriKey = '';
  @HColumnInfo(name: "x")
  String isBackUp = '';
  @HColumnInfo(name: "y")
  String userId = '';
  @HColumnInfo(name: "z")
  String? data = '';
  @HColumnInfo(name: "t")
  String isVault = 'false'; // 专门用于判断是否可用作保险库账户

  WalletEntity(
      {required this.chainType,
      required this.source,
      required this.address,
      required this.pubKey,
      required this.priKey,
      required this.isBackUp,
      required this.userId,
      required this.account,
      required this.name,
      required this.solAddress,
      required this.solPubKey,
      required this.solPriKey,
      required this.tronAddress,
      required this.tronPubKey,
      required this.tronPriKey,
      this.isVault = 'false',
      this.data,
      int? id})
      : super(id: id);

  @override
  String toString() {
    return toMap().toString();
  }

  factory WalletEntity.fromJson(Map<String, dynamic> json) =>
      _$WalletEntityFromJson(json);

  @override
  Map<String, dynamic> toJson() => _$WalletEntityToJson(this);
}

/// 钱包类型， 创建，导入
enum WalletSource { create, import, hardware }
