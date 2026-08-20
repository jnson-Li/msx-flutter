import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart' as tx;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart' as token;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart' as wallet;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart' as user;
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_base_migration.dart';

class MSXMigration2To3 extends MSXMigration {
  MSXMigration2To3() : super(2, 3);

  @override
  Future<void> migrate(Database db) async {
    await Future.wait([
      db.execute("ALTER TABLE ${tx.tableName} ADD COLUMN ${tx.columnAccount} INTEGER DEFAULT 0"),
      db.execute("ALTER TABLE ${token.tableName} ADD COLUMN ${token.columnAccount} INTEGER DEFAULT 0"),
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnName} TEXT DEFAULT ''"),
      db.execute("ALTER TABLE ${user.tableName} ADD COLUMN ${user.columnName} TEXT DEFAULT ''"),
    ]);

    var list = await getWalletList(db);
    if (list.isNotEmpty) {
      int i = 0;
      for (var w in list) {
        i += 1;
        w.name = "[[account]]$i";
        await updateWallet(db, w);
      }
      MSXWeb3AccountService.ins.setWalletNameIndex(i);
    }

    var userList = await getUserList(db);
    if (userList.isNotEmpty) {
      int j = 0;
      for (var t in userList) {
        j += 1;
        t.name = "[[mnemonic]]$j";
        await updateUser(db, t);
      }
      MSXWeb3AccountService.ins.setMnemonicNameIndex(j);
    }
  }

  Future<user.UserEntity> updateUser(Database db, user.UserEntity t) async {
    await db.update(user.tableName, t.toMap(), where: '"${user.columnId}" = ? ', whereArgs: [t.id]);
    return t;
  }

  Future<List<user.UserEntity>> getUserList(Database db) async {
    List<Map<String, Object?>> queryData = await db.query(user.tableName);
    var userList = queryData.map((e) => user.UserEntity.fromJson(e)).toList();
    userList.removeWhere((e) => e.mnemonic.isEmpty);
    return userList;
  }

  Future<wallet.WalletEntity> updateWallet(Database db, wallet.WalletEntity t) async {
    await db.update(wallet.tableName, t.toMap(), where: '"${wallet.columnId}" = ? ', whereArgs: [t.id]);
    return t;
  }

  Future<List<wallet.WalletEntity>> getWalletList(Database db) async {
    List<Map<String, Object?>> queryData = await db.query(wallet.tableName);
    var walletList = queryData.map((e) => wallet.WalletEntity.fromJson(e)).toList();
    return walletList;
  }
}
