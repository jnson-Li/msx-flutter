import 'package:json_annotation/json_annotation.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_base_entity.dart';
import 'package:jc_annotation/annotation/db/table.dart';
import 'package:jc_annotation/annotation/db/column.dart';

part 'msx_tx_entity.g.dart';

part 'msx_tx_entity.sql.dart';

enum TxType { dApp, transfer }

enum TxState {
  /// 队列中
  pending,

  /// 成功
  success,

  /// 失败
  failure,

  /// 丢失
  missing
}

@JsonSerializable()
@HTable(name: 't_Tx')
class TxEntity extends MSXBaseEntity {
  @HColumnInfo(name: "a")
  String senderAddress;
  @HColumnInfo(name: "b")
  String toAddress;
  @HColumnInfo(name: "c")
  String chainId;
  @HColumnInfo(name: "d")
  int nonce;
  @HColumnInfo(name: "e")
  String value;
  @HColumnInfo(name: "f")
  String data;

  @HColumnInfo(name: "g")
  String txHash;
  @HColumnInfo(name: "h")
  String chain;
  @HColumnInfo(name: "i")
  String txTime;
  @HColumnInfo(name: "j")
  String tokenAddress;
  @HColumnInfo(name: "k")
  String symbol;
  @HColumnInfo(name: "l")
  String amount;
  @HColumnInfo(name: "m")
  String txFee;
  @HColumnInfo(name: "n")
  String decimal;

  @HColumnInfo(name: "o")
  String userId;
  @HColumnInfo(name: "p")
  TxType txType;
  @HColumnInfo(name: "q")
  TxState txState;
  @HColumnInfo(name: "r")
  int account = 0;

  TxEntity({
    required this.senderAddress,
    required this.toAddress,
    required this.chainId,
    required this.nonce,
    required this.value,
    required this.data,
    required this.txHash,
    required this.chain,
    required this.txTime,
    required this.tokenAddress,
    required this.symbol,
    required this.amount,
    required this.txFee,
    required this.decimal,
    required this.userId,
    required this.txType,
    required this.txState,
    required this.account,
  });

  factory TxEntity.fromJson(Map<String, dynamic> json) => _$TxEntityFromJson(json);

  @override
  Map<String, dynamic> toJson() => _$TxEntityToJson(this);
}
