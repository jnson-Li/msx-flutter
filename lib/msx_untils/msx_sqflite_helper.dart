// import 'dart:io';
// import 'dart:async';
// import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
// import 'package:sqflite/sqflite.dart';
// import 'package:path/path.dart';
// import 'package:path_provider/path_provider.dart';
//
// class MSXJCSqflite {
//   MSXJCSqflite.internal();
//   //
//   static Database? _db;
//
//   Future<Database> get dataBase async {
//     if (_db == null) {
//       Directory directory = await getApplicationDocumentsDirectory();
//       String path = join(directory.path, "JCDataBase.db");
//       _db = await openDatabase(path, version: 1, onCreate: _onCreateTable);
//     }
//     return _db!;
//   }
//
//   // // 打开数据库
//   // Future<Database> open() async{
//   //   return await dataBase;
//   // }
//
//   // 关闭数据库
//   Future<void> close() async {
//     var db = await dataBase;
//     return db.close();
//   }
//
//   // 判断表是否存在
//   Future<bool> _isTableExit(Database db, String tableName) async {
//     // Database db = await MSXJCSqflite.internal().open();
//     // var result = await db.rawQuery("select * from Sqlite_master where type = 'table' and name = '$tableName'");
//     return false;
//   }
//
//   // 新建数据库表
//   Future<void> _onCreateTable(Database db, int version) async {
//     // 合约侧边栏分区的数据模型
//     // String plateConfigName = MSXPlateConfig().runtimeType.toString();
//     // if (await _isTableExit(db, kPlateConfigTableName) == false) {
//     //   await db.execute('''create table $kPlateConfigTableName(
//     //   $kPlateConfig_id integer,
//     //   $kPlateConfig_plate text)''');
//     // }
//   }
//
//   /// ----------> MSXPlateConfig <----------
//   // 插入PlateConfig
//   static Future<int> insertPlateConfig(MSXPlateConfig model) async {
//     // Database db = await MSXJCSqflite.internal().open();
//     // // String tableName = MSXPlateConfig().runtimeType.toString();
//     // var result = await db.insert(kPlateConfigTableName, model.toMap());
//     return 0;
//   }
//
//   static Future<void> insertPlateConfigs(List<MSXPlateConfig> models) async {
//     // if (models.isNotEmpty) {
//     //   // 有新的数据进来，先删除本地的缓存，再存储
//     //   deletePlateConfigs();
//     // }
//     // models.forEach((model) {
//     //   insertPlateConfig(model);
//     // });
//   }
//
//   // 查询所有的
//   static Future<List<MSXPlateConfig>> getPlateConfigs() async {
//     // Database db = await MSXJCSqflite.internal().open();
//     // // String tableName = MSXPlateConfig().runtimeType.toString();
//     // var result = await db.rawQuery("select * from $kPlateConfigTableName");
//     // return result.map((e) => MSXPlateConfig.fromJson(e)).toList();
//     return [];
//   }
//
//   // 删除
//   static Future<int> deletePlateConfigs() async {
//     // Database db = await MSXJCSqflite.internal().open();
//     // String tableName = MSXPlateConfig().runtimeType.toString();
//     // var result = await db.rawDelete("delete from $kPlateConfigTableName");
//     return 0;
//   }
// }
