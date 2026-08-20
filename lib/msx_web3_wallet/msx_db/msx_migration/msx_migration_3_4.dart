import 'package:sqflite_common/sqlite_api.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart' as wallet;
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_base_migration.dart';

class MSXMigration3To4 extends MSXMigration {
  MSXMigration3To4() : super(3, 4);

  @override
  Future<void> migrate(Database db) async {
    await Future.wait([
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnSolAddress} TEXT DEFAULT ''"),
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnSolPriKey} TEXT DEFAULT ''"),
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnSolPubKey} TEXT DEFAULT ''"),
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnTronAddress} TEXT DEFAULT ''"),
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnTronPriKey} TEXT DEFAULT ''"),
      db.execute("ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnTronPubKey} TEXT DEFAULT ''"),
    ]);
  }
}
