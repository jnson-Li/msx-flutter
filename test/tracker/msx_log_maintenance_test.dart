import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_log_file_store.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  final tracker = MSXUserBehaviorTracker();
  late Directory sandbox;
  late Directory root;
  late DateTime now;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('log_maintenance_');
    root = Directory('${sandbox.path}/logs');
    now = DateTime.now();
    tracker.setArchiveKeyForTest('ab' * 32);
    tracker.setLogDatabaseFactory(databaseFactoryFfi);
    tracker.setApplicationDocumentsDirectoryProvider(() async => sandbox);
    tracker.setTempDirectoryProvider(() async => sandbox);
    tracker.maxLogSize = 300;
    tracker.setMaintenanceHooks(now: () => now);
    await tracker.debugOverrideLogRootDirectory(root);
    await tracker.initialize();
  });
  tearDown(() async {
    tracker.setAtomicLogWriter(null);
    tracker.setQueueWriteHook(null);
    tracker.setArchiveAcknowledgeHook(null);
    tracker.setMaintenanceHooks();
    await tracker.clearLogs();
    await tracker.dispose();
    tracker.setArchiveKeyForTest(null);
    tracker.setApplicationDocumentsDirectoryProvider(null);
    tracker.setTempDirectoryProvider(null);
    await tracker.debugOverrideLogRootDirectory(null);
    await sandbox.delete(recursive: true);
  });

  test('归档正常执行，维护低频运行并暴露只读的非递归耗时指标', () async {
    expect(tracker.logPerformance['maintenance_count'], 1);
    for (var i = 0; i < 3; i++) {
      expect(
          (await tracker.recordImportantEvent('fixture-$i')).isDurable, isTrue);
      await tracker.flushLogs(forceMaintenance: false);
    }
    expect(tracker.logPerformance['maintenance_count'], 1);
    expect(tracker.logPerformance['write_count'], 3);
    expect(tracker.logPerformance['archive_count'], 4);
    now = now.add(const Duration(minutes: 5));
    await tracker.flushLogs(forceMaintenance: false);
    final metrics = tracker.logPerformance;
    expect(metrics['maintenance_count'], 2);
    for (final name in ['write', 'archive', 'maintenance']) {
      expect(metrics['${name}_last_us'], greaterThanOrEqualTo(0));
      expect(metrics['${name}_max_us'],
          greaterThanOrEqualTo(metrics['${name}_last_us']!));
    }
    expect(() => metrics['write_count'] = 0, throwsUnsupportedError);
    expect(await tracker.pendingLogCount(), 0);
    now = now.add(const Duration(days: 8));
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], 3);
    expect(await root.list(recursive: true).isEmpty, isTrue);
  });

  test('新增归档带来容量压力时不等待维护间隔', () async {
    tracker.maxLogSize = 0.1;
    await tracker.flushLogs(forceMaintenance: false);
    final count = tracker.logPerformance['maintenance_count']!;
    now = now.add(const Duration(seconds: 1));
    expect(
        (await tracker.recordImportantEvent('large', data: {
          'payload': 'x' * 70000,
        }))
            .isDurable,
        isTrue);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 1);
    expect(await tracker.pendingLogCount(), 0);
  });

  test('维护暂停期间新日志仍可落盘，清空等待维护且并发 flush 只执行一次', () async {
    final entered = Completer<void>();
    final release = Completer<void>();
    var calls = 0;
    tracker.setMaintenanceHooks(
        now: () => now,
        before: () async {
          calls++;
          entered.complete();
          await release.future;
        });
    final flush = tracker.flushLogs(forceMaintenance: false);
    final sameFlush = tracker.flushLogs(forceMaintenance: false);
    await entered.future;
    Future<void>? clear;
    try {
      final result = await tracker
          .recordImportantEvent('during-maintenance')
          .timeout(const Duration(seconds: 5));
      expect(result.isDurable, isTrue);
      expect(await tracker.pendingLogCount(), 1);
      var cleared = false;
      clear = tracker.clearLogs().then((_) {
        cleared = true;
      });
      await Future<void>.delayed(Duration.zero);
      expect(cleared, isFalse);
      expect(calls, 1);
    } finally {
      release.complete();
      await Future.wait([flush, sameFlush]);
      await clear;
      tracker.setMaintenanceHooks(now: () => now);
    }
    expect(await tracker.pendingLogCount(), 0);
    expect(await root.list(recursive: true).isEmpty, isTrue);
  });

  test('文件归档暂停不阻塞后续 SQLite 接收，并保持两条事件各归档一次', () async {
    final entered = Completer<void>();
    final release = Completer<void>();
    var writes = 0;
    tracker.setAtomicLogWriter((file, bytes) async {
      if (++writes == 1) {
        entered.complete();
        await release.future;
      }
      await MSXLogFileStore.atomicWrite(file, bytes);
    });
    await tracker.recordImportantEvent('first');
    final flush = tracker.flushLogs(forceMaintenance: false);
    await entered.future;
    try {
      expect(
          (await tracker
                  .recordImportantEvent('second')
                  .timeout(const Duration(seconds: 5)))
              .isDurable,
          isTrue);
    } finally {
      release.complete();
      await flush;
    }
    final names = <String>[];
    await for (final file in root.list(recursive: true)) {
      if (file is File && file.path.endsWith('.json')) {
        for (final event in jsonDecode(await file.readAsString()) as List) {
          if (event['event_name'] is String) {
            names.add(event['event_name'] as String);
          }
        }
      }
    }
    expect(names, unorderedEquals(['first', 'second']));
  });

  test('维护失败不推进成功时间，失败有指标且下一次可立即重试', () async {
    var failing = true;
    tracker.setMaintenanceHooks(
        now: () => now,
        before: () async {
          if (failing) throw StateError('synthetic maintenance failure');
        });
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.lastArchiveErrorType, 'StateError');
    expect(tracker.logPerformance['maintenance_failures'], 1);
    expect((await tracker.recordImportantEvent('after-failure')).isDurable,
        isTrue);
    failing = false;
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.lastArchiveErrorType, isNull);
    expect(tracker.logPerformance['maintenance_count'], 2);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], 2);
    tracker.setQueueWriteHook((_) async {
      throw StateError('synthetic write failure');
    });
    expect((await tracker.recordImportantEvent('write-failure')).isDurable,
        isFalse);
    expect(tracker.logPerformance['write_failures'], 1);
    tracker.setQueueWriteHook(null);
  });

  test('持续超限且无新增数据时不重复维护，新增归档仍立即触发', () async {
    // 小于 SQLite 自身最小占用，维护后仍然超限且没有可淘汰文件。
    tracker.maxLogSize = 0.001;
    await tracker.flushLogs(forceMaintenance: false);
    final count = tracker.logPerformance['maintenance_count']!;
    for (var i = 0; i < 3; i++) {
      await tracker.flushLogs(forceMaintenance: false);
    }
    expect(tracker.logPerformance['maintenance_count'], count);

    expect(
        (await tracker.recordImportantEvent('new-archive')).isDurable, isTrue);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 1);
    expect(await tracker.pendingLogCount(), 0);
    expect(await root.list(recursive: true).isEmpty, isTrue);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 1);

    now = now.add(const Duration(minutes: 5));
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 2);
    await tracker.flushLogs();
    expect(tracker.logPerformance['maintenance_count'], count + 3);
  });

  test('确认失败后同进程重放不重复累计归档字节或事件', () async {
    Future<int> archiveBytes() async {
      var bytes = 0;
      await for (final file in root.list(recursive: true)) {
        if (file is File && file.path.endsWith('.json')) {
          bytes += await file.length();
        }
      }
      return bytes;
    }

    final count = tracker.logPerformance['maintenance_count'];
    tracker.setArchiveAcknowledgeHook((_) async {
      throw StateError('synthetic acknowledge failure');
    });
    await tracker.recordImportantEvent('replayed');
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.lastArchiveErrorType, 'StateError');
    expect(await tracker.pendingLogCount(), 1);
    final bytes = await archiveBytes();
    expect(bytes, greaterThan(0));
    expect(tracker.cachedArchiveBytesForTest, bytes);

    tracker.setArchiveAcknowledgeHook(null);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.lastArchiveErrorType, isNull);
    expect(await tracker.pendingLogCount(), 0);
    expect(await archiveBytes(), bytes);
    expect(tracker.cachedArchiveBytesForTest, bytes);
    // 未强制维护刷新缓存，因此这里验证的是增量记账及重放路径。
    expect(tracker.logPerformance['maintenance_count'], count);
    final files =
        await root.list(recursive: true).where((f) => f is File).toList();
    expect(files, hasLength(1));
    final events =
        jsonDecode(await (files.single as File).readAsString()) as List;
    expect(events.where((e) => e['event_name'] == 'replayed'), hasLength(1));
  });

  test('持续超限时预算修改和根目录切换仍立即维护', () async {
    tracker.maxLogSize = 0.001;
    await tracker.flushLogs(forceMaintenance: false);
    final count = tracker.logPerformance['maintenance_count']!;
    tracker.maxLogSize = 0.002;
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 1);
    final replacement = Directory('${sandbox.path}/replacement');
    await tracker.debugOverrideLogRootDirectory(replacement);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 2);
    await tracker.flushLogs(forceMaintenance: false);
    expect(tracker.logPerformance['maintenance_count'], count + 2);
  });
}
