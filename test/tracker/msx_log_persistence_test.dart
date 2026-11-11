import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_log_file_store.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _UnusedContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  final initialLogBudget = MSXUserBehaviorTracker().maxLogSize;
  late Directory sandbox;
  late Directory root;
  late MSXUserBehaviorTracker tracker;

  Map<String, dynamic> event(String name, {int? hour, int size = 0}) {
    final now = DateTime.now();
    return {
      'event_name': name,
      'payload': '中' * size,
      'timestamp': DateTime(now.year, now.month, now.day, hour ?? now.hour)
          .toIso8601String()
    };
  }

  Future<List<Map<String, dynamic>>> readEvents() async {
    final result = <Map<String, dynamic>>[];
    await for (final file in root.list(recursive: true)) {
      if (file is File && file.path.endsWith('.json')) {
        final entries = jsonDecode(await file.readAsString()) as List;
        result.addAll(entries
            .cast<Map<String, dynamic>>()
            .where((e) => e['entry_type'] != 'base_info'));
      }
    }
    return result;
  }

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('msx_durable_logs_');
    root = Directory(p.join(sandbox.path, 'user_behavior_logs'));
    tracker = MSXUserBehaviorTracker();
    tracker.setArchiveKeyForTest(List.filled(64, 'a').join());
    tracker.setLogDatabaseFactory(databaseFactoryFfi);
    tracker.setApplicationDocumentsDirectoryProvider(() async => sandbox);
    tracker.setTempDirectoryProvider(() async => sandbox);
    tracker.maxLogSize = 300;
    tracker.setAtomicLogWriter(null);
    tracker.setQueueWriteHook(null);
    tracker.setArchiveAcknowledgeHook(null);
    tracker.onWriteFailure = null;
    await tracker.debugOverrideLogRootDirectory(root);
    await tracker.initialize();
    await tracker.clearLogs();
  });

  tearDown(() async {
    tracker.setAtomicLogWriter(null);
    tracker.setQueueWriteHook(null);
    tracker.setArchiveAcknowledgeHook(null);
    tracker.onWriteFailure = null;
    await tracker.clearLogs();
    await tracker.dispose();
    tracker.setArchiveKeyForTest(null);
    tracker.setApplicationDocumentsDirectoryProvider(null);
    tracker.setTempDirectoryProvider(null);
    tracker.setZipDirectoryDelegate(null);
    await tracker.debugOverrideLogRootDirectory(null);
    await sandbox.delete(recursive: true);
  });

  test('默认全局日志预算为 300 MiB，配置单位保持 MiB', () {
    expect(initialLogBudget, 300 * 1024 * 1024);
    expect(tracker.maxLogSize, 300 * 1024 * 1024);
  });

  // 通过 Dio 拦截器返回模拟响应，验证日志等待与业务响应的关系，不访问网络。
  test('开启行为追踪的 POST 等待日志持久化后返回且只发送一次', () async {
    final entered = Completer<void>();
    final release = Completer<void>();
    tracker.setQueueWriteHook((_) async {
      entered.complete();
      await release.future;
    });
    var calls = 0;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        calls++;
        handler
            .resolve(Response(requestOptions: options, statusCode: 200, data: {
          'rc': 0,
          'result': {'ok': true}
        }));
      }));
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');
    var completed = false;
    final response =
        request.post(path: '/test', isBehaviorTracker: true).then((value) {
      completed = true;
      return value;
    });
    await entered.future;
    expect(completed, isFalse);
    release.complete();
    expect(await response, {'ok': true});
    expect(calls, 1);
    expect(await tracker.pendingLogCount(), 1);
    dio.close();
  });

  test('RWA 止盈止损 GET 返回原始业务数据，归档只记录排查字段', () async {
    const path = '/ex/future-u/trade/rwa/entrust/profit-list';
    final result = {
      'items': [
        {'symbol': 'AAPL', 'stopPrice': '350.125', 'uid': 'private-fixture'},
      ],
    };
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': result},
        ));
      }));
    addTearDown(dio.close);
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');
    expect(await request.get(path: path, isBehaviorTracker: true), result);

    await tracker.flushLogs();
    final event = (await readEvents()).singleWhere(
      (event) => (event['api_path'] as String?)?.endsWith(path) ?? false,
    );
    expect(event['status_code'], 200);
    expect(event['diagnostic_response'], {
      'rc': 0,
      'result': {
        'items': {
          'count': 1,
          'rows': [{'symbol': 'AAPL', 'stopPrice': '350.125'}],
        },
      },
    });
  });

  test('日志落盘失败明确报告，成功业务响应不变且不重发请求', () async {
    tracker.setQueueWriteHook(
        (_) async => throw const FileSystemException('mock disk failure'));
    var calls = 0;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        calls++;
        handler
            .resolve(Response(requestOptions: options, statusCode: 200, data: {
          'rc': 0,
          'result': {'ok': true}
        }));
      }));
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');
    expect(await request.post(path: '/test', isBehaviorTracker: true),
        {'ok': true});
    expect(calls, 1);
    expect(
        tracker.lastWriteFailure?.status, MSXLogWriteStatus.bufferedForRetry);
    expect(tracker.bufferedLogCount, 1);
    dio.close();
  });

  test('接收成功表示已持久化，归档失败仍保留队列而非仅在内存中', () async {
    tracker.setAtomicLogWriter(
        (_, __) async => throw const FileSystemException('mock'));
    final result = await tracker.enqueueLogForTest(event('durable'));
    expect(result.isDurable, isTrue);
    await tracker.flushLogs();
    expect(tracker.bufferedLogCount, 0);
    expect(await tracker.pendingLogCount(), 1);
    expect(tracker.lastArchiveErrorType, 'FileSystemException');
    tracker.setAtomicLogWriter(null);
    await tracker.flushLogs();
    expect(await tracker.pendingLogCount(), 0);
    expect((await readEvents()).single['event_name'], 'durable');
  });

  test('归档期间新增事件不被清空，SQLite 接收与刷盘正确串行', () async {
    final entered = Completer<void>();
    final release = Completer<void>();
    var writes = 0;
    tracker.setAtomicLogWriter((file, bytes) async {
      if (writes++ == 0) {
        entered.complete();
        await release.future;
      }
      await MSXLogFileStore.atomicWrite(file, bytes);
    });
    await tracker.enqueueLogForTest(event('first'));
    final flush = tracker.flushLogs();
    await entered.future;
    final second = tracker.enqueueLogForTest(event('second'));
    release.complete();
    await flush;
    expect((await second).isDurable, isTrue);
    await tracker.flushLogs();
    expect((await readEvents()).map((e) => e['event_name']),
        unorderedEquals(['first', 'second']));
  });

  test('写完文件但确认失败，重启恢复同一批次文件且不重复事件', () async {
    tracker.setArchiveAcknowledgeHook(
        (_) async => throw StateError('mock crash before ack'));
    await tracker.enqueueLogForTest(event('once'));
    await tracker.flushLogs();
    final before = await tracker.debugInspectLogStorage();
    expect(await tracker.pendingLogCount(), 1);
    await tracker.dispose();
    tracker.setArchiveAcknowledgeHook(null);
    await tracker.initialize();
    final after = await tracker.debugInspectLogStorage();
    expect(after['files'], before['files']);
    expect((await readEvents()).map((e) => e['event_name']), ['once']);
    expect(await tracker.pendingLogCount(), 0);
  });

  test('部分分区或后续分片失败，重试不重复已成功的文件', () async {
    var writes = 0;
    tracker.setAtomicLogWriter((file, bytes) async {
      if (++writes == 2) throw const FileSystemException('mock');
      await MSXLogFileStore.atomicWrite(file, bytes);
    });
    await tracker.enqueueLogForTest(event('first', hour: 12, size: 60000));
    await tracker.enqueueLogForTest(event('second', hour: 12, size: 60000));
    await tracker.enqueueLogForTest(event('third', hour: 13));
    await tracker.flushLogs();
    expect(await tracker.pendingLogCount(), 2);
    expect((await readEvents()).single['event_name'], 'first');
    tracker.setAtomicLogWriter(null);
    await tracker.flushLogs();
    expect((await readEvents()).map((e) => e['event_name']),
        unorderedEquals(['first', 'second', 'third']));
  });

  test('大于普通分片目标的事件单独落盘，4MB 以上明确返回 tooLarge', () async {
    final large = await tracker.enqueueLogForTest(event('large', size: 100000));
    expect(large.isDurable, isTrue);
    await tracker.flushLogs();
    expect((await readEvents()).single['payload'], '中' * 100000);
    final oversized =
        await tracker.enqueueLogForTest(event('too-large', size: 1500000));
    expect(oversized.status, MSXLogWriteStatus.failed);
    expect(oversized.failure, MSXLogFailure.tooLarge);
    await tracker.flushLogs();
    expect(await tracker.pendingLogCount(), 0);
    final entries = await readEvents();
    expect(entries.length, 2);
    final diagnostic =
        entries.singleWhere((e) => e['event_type'] == 'log_write_failure');
    expect(diagnostic['source_event_id'], oversized.eventId);
    expect(diagnostic['reason'], 'tooLarge');
    expect(diagnostic['encoded_bytes'], greaterThan(4 * 1024 * 1024));
    expect(diagnostic['limit_bytes'], 4 * 1024 * 1024);
    expect(diagnostic.containsKey('payload'), isFalse);
    // 从 SQLite 到归档再到公开读取链路都能找到这条诊断，原始超大事件没有保存。
    expect(
        (await tracker.getAllLogs(_UnusedContext()))
            .where((e) => e['event_type'] == 'log_write_failure')
            .length,
        1);
  });

  test('磁盘接收失败返回 bufferedForRetry，恢复后同一事件可以成功落盘', () async {
    tracker.setQueueWriteHook(
        (_) async => throw const FileSystemException('mock full disk'));
    final failures = <MSXLogWriteResult>[];
    tracker.onWriteFailure = failures.add;
    final result =
        await tracker.recordImportantEvent('critical', data: {'count': 1});
    expect(result.isDurable, isFalse);
    expect(result.status, MSXLogWriteStatus.bufferedForRetry);
    expect(tracker.bufferedLogCount, 1);
    expect(failures.single.eventId, result.eventId);
    tracker.setQueueWriteHook(null);
    await tracker.flushLogs();
    expect(tracker.bufferedLogCount, 0);
    expect((await readEvents()).single['_log_id'], result.eventId);
  });

  test('持续存储故障时普通日志明确失败，已接收缓冲不被覆盖', () async {
    tracker.setQueueWriteHook(
        (_) async => throw const FileSystemException('mock'));
    final first = await tracker.enqueueLogForTest(event('first'));
    expect(first.status, MSXLogWriteStatus.bufferedForRetry);
    var rejected = 0;
    for (var i = 0; i < 1100; i++) {
      final result = await tracker.enqueueLogForTest(event('small-$i'));
      if (result.failure == MSXLogFailure.busy) rejected++;
    }
    expect(rejected, 101);
    expect(tracker.bufferedLogCount, 1000);
    expect(tracker.bufferedLogBytes, lessThanOrEqualTo(4 * 1024 * 1024));
    await tracker.clearLogs();
  });

  test('事件入队后不受外部修改影响，结构化秘密字段已遮蔽', () async {
    final details = {'value': 'before', 'password': 'fixture'};
    final result =
        tracker.enqueueLogForTest({...event('fixed'), 'details': details});
    details['value'] = 'after';
    expect((await result).isDurable, isTrue);
    await tracker.flushLogs();
    expect((await readEvents()).single['details'],
        {'value': 'before', 'password': '[REDACTED]'});
    expect(
        (await tracker
                .enqueueLogForTest({...event('invalid'), 'bad': Object()}))
            .failure,
        MSXLogFailure.encoding);
  });

  test('清空日志同时清空磁盘队列，重启不会恢复已主动删除的数据', () async {
    tracker.setAtomicLogWriter(
        (_, __) async => throw const FileSystemException('mock'));
    await tracker.enqueueLogForTest(event('old'));
    await tracker.flushLogs();
    await tracker.clearLogs();
    expect(await tracker.pendingLogCount(), 0);
    await tracker.dispose();
    tracker.setAtomicLogWriter(null);
    await tracker.initialize();
    expect(await readEvents(), isEmpty);
  });

  test('读取同时包含未归档队列，文件已写未确认时不会重复；不完整导出报错', () async {
    tracker.setAtomicLogWriter(
        (_, __) async => throw const FileSystemException('mock'));
    await tracker.enqueueLogForTest(event('pending'));
    final logs = await tracker.getAllLogs(_UnusedContext());
    expect(logs.where((e) => e['event_name'] == 'pending').length, 1);
    await expectLater(tracker.debugCreateLogArchive(), throwsStateError);
    tracker.setAtomicLogWriter(null);
    tracker.setArchiveAcknowledgeHook((_) async => throw StateError('mock'));
    final written = await tracker.getAllLogs(_UnusedContext());
    expect(written.where((e) => e['event_name'] == 'pending').length, 1);
  });

  test('保留策略按全局预算淘汰最旧归档，保护未确认批次并保留 7 天内数据', () async {
    final now = DateTime.now();
    String day(DateTime t) =>
        '${t.year.toString().padLeft(4, '0')}_${t.month.toString().padLeft(2, '0')}_${t.day.toString().padLeft(2, '0')}';
    final expired = Directory(
        p.join(root.path, day(now.subtract(const Duration(days: 8)))));
    final recent = Directory(p.join(root.path, day(now)));
    await expired.create();
    await recent.create();
    final old = File(p.join(expired.path, '12.json'));
    final protected = File(p.join(expired.path, '13_pending.json'));
    final first = File(p.join(recent.path, '01.json'));
    final latest = File(p.join(recent.path, '02.json'));
    for (final file in [old, protected, first, latest]) {
      await file.writeAsString('x' * 100);
    }
    await first.setLastModified(now.subtract(const Duration(hours: 2)));
    await latest.setLastModified(now);
    final store = MSXLogFileStore(onMaintenanceError: (_) => fail('预算应可满足'));
    await store.maintain(
        root: root,
        maxDiskBytes: 200,
        queueDiskBytes: 0,
        protectedPaths: {p.relative(protected.path, from: root.path)},
        now: now);
    expect(await old.exists(), isFalse);
    expect(await protected.exists(), isTrue);
    expect(await first.exists(), isFalse);
    expect(await latest.exists(), isTrue);
  });

  test('旧大文件不读取不覆盖，新文件和旧 JSON 可共同保留', () async {
    final now = DateTime.now();
    final day =
        '${now.year}_${now.month.toString().padLeft(2, '0')}_${now.day.toString().padLeft(2, '0')}';
    final directory = await Directory(p.join(root.path, day)).create();
    final file = File(p.join(directory.path, '12.json'));
    final content = 'x' * (MSXLogFileStore.segmentBytes + 1);
    await file.writeAsString(content);
    await tracker.enqueueLogForTest(event('new'));
    await tracker.flushLogs();
    expect(await file.readAsString(), content);
    expect(tracker.lastArchiveErrorType, isNull);
  });

  test('真实临时写入失败保留原文件，损坏历史文件不阻塞新归档', () async {
    final file = File(p.join(root.path, 'atomic.json'));
    await file.writeAsString('[{"event_name":"saved"}]');
    await Directory('${file.path}.tmp').create();
    await expectLater(MSXLogFileStore.atomicWrite(file, utf8.encode('[]')),
        throwsA(isA<FileSystemException>()));
    expect(jsonDecode(await file.readAsString()), [
      {'event_name': 'saved'}
    ]);
    await File(p.join(root.path, 'corrupt.json')).writeAsString('broken');
    await tracker.enqueueLogForTest(event('new'));
    await tracker.flushLogs();
    expect(await tracker.pendingLogCount(), 0);
  });
}
