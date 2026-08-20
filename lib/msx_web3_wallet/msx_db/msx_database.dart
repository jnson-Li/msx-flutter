import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart' as user;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart' as wallet;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_token/token_entity.dart' as token;
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_tx/tx_entity.dart' as tx;
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_base_migration.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_migration_1_2.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_migration_2_3.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_migration_3_4.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_migration/msx_migration_4_5.dart';
import 'package:sqflite/sqflite.dart';

const String defaultDBName = 'JU_WALLET';
const String testDBName = 'JU_WALLET_TEST';
const int dbVersion = 5;

class MSXDateBase {
  static late MSXDateBase jcDateBase;

  static Future<void> initDataBase() async {
    jcDateBase = MSXDateBase();
    await jcDateBase._initDateBase();
  }

  static Future<void> switchToTestDataBase() async {
    await jcDateBase.db.close();
    var path = await jcDateBase._getDbPath(isTest: true);
    // 数据库初始化
    jcDateBase.db = await openDatabase(path, // 数据库path
        version: dbVersion, // 当前的版本
        onConfigure: jcDateBase._onConfigure, // 配置
        onCreate: jcDateBase._onCreate, // 创建
        onUpgrade: jcDateBase._onUpgrade //升级
        );
  }

  /// 数据库实例
  late Database db;

  _initDateBase() async {
    var path = await _getDbPath();

    MSXMigrationUtils.addMigration(MSXMigration1To2());
    MSXMigrationUtils.addMigration(MSXMigration2To3());
    MSXMigrationUtils.addMigration(MSXMigration3To4());
    MSXMigrationUtils.addMigration(MSXMigration4To5());
    // 数据库初始化
    db = await openDatabase(path, // 数据库path
        version: dbVersion, // 当前的版本
        onConfigure: _onConfigure, // 配置
        onCreate: _onCreate, // 创建
        onUpgrade: _onUpgrade //升级
        );
  }

  /// Prototype of the function called before calling [onCreate]/[onUpdate]/[onOpen]
  /// when the database is open.
  Future<void> _onConfigure(Database db) async {}

  /// 数据库初始化创建
  Future<void> _onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      await txn.execute(wallet.tableSql);
      await txn.execute(user.tableSql);
      await txn.execute(token.tableSql);
      await txn.execute(tx.tableSql);
    });
  }

  /// 数据库升级
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await MSXMigrationUtils.onUpgrade(db, oldVersion, newVersion);
  }

  Future<String> _getDbPath({bool isTest = false}) async {
    var dbName = isTest ? testDBName : defaultDBName;
    var databasesPath = await getDatabasesPath();
    String path = '$databasesPath/$dbName.db';
    return path;
  }

  ///  谨慎使用删除
  Future<void> clearDateBase() async {
    await deleteDatabase(await _getDbPath());
    await _initDateBase();
  }
}
