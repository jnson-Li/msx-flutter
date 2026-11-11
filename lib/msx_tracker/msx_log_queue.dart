import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'msx_log_file_store.dart';

/// SQLite 中的待归档批次。路径和内容在写 JSON 前确定，失败/重启沿用同一文件。
class MSXLogArchiveBatch {
  MSXLogArchiveBatch(this.id, this.path, this.base, this.records);
  final String id;
  final String path;
  final String base;
  final List<MSXBufferedLog> records;

  Uint8List encode() {
    // Re-sanitize at the final archive boundary, including batches recovered
    // from disk that may have been queued by an older app version.
    final safeBase = jsonEncode(MSXBufferedLog.sanitize(jsonDecode(base)));
    final bytes = BytesBuilder(copy: false)..add(utf8.encode('[$safeBase'));
    for (final record in records) {
      bytes.addByte(44);
      final event = jsonDecode(utf8.decode(record.bytes));
      bytes.add(utf8.encode(jsonEncode(MSXBufferedLog.sanitize(event))));
    }
    bytes.addByte(93);
    return bytes.takeBytes();
  }
}

class MSXLogQueueFull implements Exception {}

/// 单独存放于归档目录旁的持久化队列，数据库不会被压缩导出或过期文件清理删除。
/// FULL 同步的事务提交成功才算接收成功；重试复用 event id，避免不确定提交重复入库。
class MSXLogQueue {
  MSXLogQueue._(this.database, this.path);
  final Database database;
  final String path;

  static Future<MSXLogQueue> open(String path, DatabaseFactory factory) async {
    await Directory(p.dirname(path)).create(recursive: true);
    final database = await factory.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) async {
            await db.rawQuery('PRAGMA journal_mode = DELETE');
            await db.execute('PRAGMA synchronous = FULL');
            await db.execute('PRAGMA auto_vacuum = INCREMENTAL');
          },
          onCreate: (db, _) async {
            await db.execute(
                'CREATE TABLE events (seq INTEGER PRIMARY KEY AUTOINCREMENT, '
                'id TEXT NOT NULL UNIQUE, timestamp TEXT NOT NULL, payload BLOB NOT NULL, batch_id TEXT)');
            await db
                .execute('CREATE INDEX events_batch ON events(batch_id, seq)');
            await db.execute(
                'CREATE TABLE batches (id TEXT PRIMARY KEY, path TEXT NOT NULL, '
                'base TEXT NOT NULL, created_at INTEGER NOT NULL)');
            // 已归档收据仅保留 ID，覆盖“提交成功但客户端未收到确认”的幂等重试。
            await db.execute(
                'CREATE TABLE receipts (id TEXT PRIMARY KEY, archived_at INTEGER NOT NULL)');
            await db
                .execute('CREATE INDEX receipts_age ON receipts(archived_at)');
            // 与事件在同一事务内维护字节数，高频写入不再逐次扫描整个队列。
            await db.execute(
                'CREATE TABLE usage (id INTEGER PRIMARY KEY, payload_bytes INTEGER NOT NULL)');
            await db.insert('usage', {'id': 1, 'payload_bytes': 0});
          },
        ));
    return MSXLogQueue._(database, path);
  }

  Future<void> enqueue(MSXBufferedLog record, int maxPendingBytes) =>
      enqueueBatch([record], maxPendingBytes);

  /// 同一事务提交已排队事件，减少高频写入的同步次数；失败整批回滚。
  /// 重试继续核对事件及归档收据，不增加重复 ID 的容量计数。
  Future<void> enqueueBatch(
      List<MSXBufferedLog> records, int maxPendingBytes) async {
    await database.transaction((txn) async {
      var usage = Sqflite.firstIntValue(
          await txn.rawQuery('SELECT payload_bytes FROM usage WHERE id = 1'))!;
      var addedBytes = 0;
      for (final record in records) {
        final known = await txn.rawQuery(
            'SELECT id FROM events WHERE id = ? '
            'UNION ALL SELECT id FROM receipts WHERE id = ? LIMIT 1',
            [record.id, record.id]);
        if (known.isNotEmpty) continue;
        if (usage + record.bytes.length > maxPendingBytes) {
          throw MSXLogQueueFull();
        }
        await txn.insert('events', {
          'id': record.id,
          'timestamp': record.timestamp.toIso8601String(),
          'payload': record.bytes
        });
        usage += record.bytes.length;
        addedBytes += record.bytes.length;
      }
      await txn.rawUpdate(
          'UPDATE usage SET payload_bytes = payload_bytes + ? WHERE id = 1',
          [addedBytes]);
    });
  }

  MSXBufferedLog _record(Map<String, Object?> row) => MSXBufferedLog.encoded(
      row['id'] as String,
      DateTime.parse(row['timestamp'] as String),
      Uint8List.fromList(row['payload'] as List<int>));

  /// 先持久化批次归属再写文件。正常批次目标 256KB；单条较大事件独占文件，
  /// 不因超过普通分片目标而删除。一次最多取 50 条，避免恢复时加载整个队列。
  Future<MSXLogArchiveBatch?> claim(Map<String, dynamic> baseInfo) {
    return database.transaction((txn) async {
      final existing =
          await txn.query('batches', orderBy: 'created_at, id', limit: 1);
      if (existing.isNotEmpty) {
        final batch = existing.single;
        final rows = await txn.query('events',
            where: 'batch_id = ?', whereArgs: [batch['id']], orderBy: 'seq');
        return MSXLogArchiveBatch(
            batch['id'] as String,
            batch['path'] as String,
            batch['base'] as String,
            rows.map(_record).toList());
      }
      // 先取元信息，再按分片预算读取正文；50 条大日志也不会同时加载到内存。
      final rows = await txn.rawQuery(
          'SELECT id, timestamp, length(payload) AS size FROM events WHERE batch_id IS NULL ORDER BY seq LIMIT 50');
      if (rows.isEmpty) return null;
      final base = jsonEncode(MSXBufferedLog.sanitize(baseInfo));
      final records = <MSXBufferedLog>[];
      var bytes = utf8.encode(base).length + 2;
      String? partition;
      for (final row in rows) {
        final time = DateTime.parse(row['timestamp'] as String).toLocal();
        final size = row['size'] as int;
        final day = '${time.year.toString().padLeft(4, '0')}_'
            '${time.month.toString().padLeft(2, '0')}_${time.day.toString().padLeft(2, '0')}';
        final key = '$day/${time.hour.toString().padLeft(2, '0')}';
        if (records.isNotEmpty &&
            (key != partition ||
                bytes + size + 1 > MSXLogFileStore.segmentBytes)) {
          break;
        }
        partition = key;
        final payload =
            await txn.query('events', where: 'id = ?', whereArgs: [row['id']]);
        records.add(_record(payload.single));
        bytes += size + 1;
      }
      final id = const Uuid().v4();
      final path = '${partition}_$id.json';
      await txn.insert('batches', {
        'id': id,
        'path': path,
        'base': base,
        'created_at': DateTime.now().millisecondsSinceEpoch
      });
      final batch = txn.batch();
      for (final record in records) {
        batch.update('events', {'batch_id': id},
            where: 'id = ?', whereArgs: [record.id]);
      }
      await batch.commit(noResult: true);
      return MSXLogArchiveBatch(id, path, base, records);
    });
  }

  /// 归档完成与事件删除在同一个事务中确认；任何失败都保留可恢复批次。
  Future<void> acknowledge(String id) async {
    await database.transaction((txn) async {
      await txn.rawInsert(
          'INSERT OR IGNORE INTO receipts(id, archived_at) '
          'SELECT id, ? FROM events WHERE batch_id = ?',
          [DateTime.now().millisecondsSinceEpoch, id]);
      await txn.rawUpdate(
          'UPDATE usage SET payload_bytes = payload_bytes - (SELECT COALESCE(SUM(length(payload)), 0) FROM events WHERE batch_id = ?) WHERE id = 1',
          [id]);
      await txn.delete('events', where: 'batch_id = ?', whereArgs: [id]);
      await txn.delete('batches', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<Set<String>> protectedPaths() async =>
      (await database.query('batches', columns: ['path']))
          .map((r) => r['path'] as String)
          .toSet();

  Future<int> get pendingCount async => Sqflite.firstIntValue(
      await database.rawQuery('SELECT COUNT(*) FROM events'))!;

  Future<List<MSXBufferedLog>> readPending() async =>
      (await database.query('events', orderBy: 'seq')).map(_record).toList();

  Future<void> compact() async {
    await database.delete('receipts', where: 'archived_at < ?', whereArgs: [
      DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch
    ]);
    await database.execute('PRAGMA incremental_vacuum');
  }

  Future<void> clear() async {
    await database.transaction((txn) async {
      for (final table in ['events', 'batches', 'receipts']) {
        await txn.delete(table);
      }
      await txn.rawUpdate('UPDATE usage SET payload_bytes = 0 WHERE id = 1');
    });
    await database.execute('PRAGMA incremental_vacuum');
  }

  Future<int> get diskBytes async {
    var size = 0;
    for (final suffix in ['', '-journal', '-wal', '-shm']) {
      final file = File('$path$suffix');
      if (await file.exists()) size += await file.length();
    }
    return size;
  }

  Future<void> close() => database.close();
}
