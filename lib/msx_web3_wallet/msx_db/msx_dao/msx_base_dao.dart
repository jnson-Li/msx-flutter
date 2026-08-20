import 'dart:async';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_base_entity.dart';
import 'package:sqflite/sqflite.dart';

extension MSXStringSqlExt on String {
  String get safeWord => '`$this`';
  String get stringValue => "'$this'";
}

abstract class MSXBaseDao<T extends MSXBaseEntity> {
  Database db;

  MSXBaseDao(this.db);

  String getTableName();

  String get getSafeTableName {
    return '`${getTableName()}`';
  }

  String getTableColumnId();

  T createEntry(Map<String, Object?> map);

  Future<T> insert(T t) async {
    var id = await db.insert(getSafeTableName, t.toMap());
    t.id = id;
    return t;
  }

  Future<T> insertOrUpdate(T t) async {
    return t.id == null ? insert(t) : update(t);
  }

  Future<T> update(T t) async {
    await db.update(getSafeTableName, t.toMap(), where: '"${getTableColumnId()}" = ? ', whereArgs: [t.id]);
    return t;
  }

  Future<bool> updateList(List<T> list) async {
    Completer<bool> success = Completer();
    db
        .transaction((txn) async {
          for (int i = 0; i < list.length; i++) {
            T t = list[i];
            await txn.update(getSafeTableName, t.toMap(), where: '"${getTableColumnId()}" = ? ', whereArgs: [t.id]);
          }
        })
        .then(
          (value) => success.complete(true),
        )
        .catchError(
          (error) => success.completeError(error),
        );
    return success.future;
  }

  Future<T?> getEntityById(int id) async {
    List<Map<String, Object?>> entities =
        await db.query(getSafeTableName, where: '"${getTableColumnId()}" = ? ', whereArgs: [id]);
    if (entities.isNotEmpty) {
      return createEntry(entities[0]);
    }
    return null;
  }

  Future<List<T>> getAllEntity() async {
    List<Map<String, Object?>> entities = await db.query(getSafeTableName);
    return entities.map((e) => createEntry(e)).toList();
  }

  Future<List<T>> queryEntities(Map<String, Object>? queryParams, {int? limit, String? orderBy}) async {
    if (queryParams == null || queryParams.isEmpty) {
      return getAllEntity();
    }
    String where = queryParams.keys.map((e) => "$e = ?").toList().join(" AND ");
    List<Object> whereArgs = queryParams.values.toList();
    List<Map<String, Object?>> entities =
        await db.query(getSafeTableName, where: where, whereArgs: whereArgs, limit: limit, orderBy: orderBy);
    return entities.map((e) => createEntry(e)).toList();
  }

  Future<T> remove(T t) async {
    await db.delete(getSafeTableName, where: '"${getTableColumnId()}" = ? ', whereArgs: [t.id]);
    return t;
  }

  Future<void> removeAll() async {
    await db.delete(getSafeTableName);
  }
}
