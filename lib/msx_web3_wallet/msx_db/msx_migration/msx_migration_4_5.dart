import 'package:sqflite_common/sqlite_api.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart' as wallet;
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_base_migration.dart';

class MSXMigration4To5 extends MSXMigration {
  MSXMigration4To5() : super(4, 5);

  @override
  Future<void> migrate(Database db) async {
    await Future.wait([
      db.execute(
          "ALTER TABLE ${wallet.tableName} ADD COLUMN ${wallet.columnIsVault} TEXT DEFAULT 'false'"),
    ]);
  }
}
