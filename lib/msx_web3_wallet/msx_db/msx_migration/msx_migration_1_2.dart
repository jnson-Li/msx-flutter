import 'package:sqflite_common/sqlite_api.dart';

import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart' as tx;
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_base_migration.dart';

class MSXMigration1To2 extends MSXMigration {
  MSXMigration1To2() : super(1, 2);

  @override
  Future<void> migrate(Database db) async {
    /// 添加app发送的交易数据表
    await db.execute(tx.tableSql);
  }
}
