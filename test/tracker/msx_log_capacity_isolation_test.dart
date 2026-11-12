import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_log_file_store.dart';
import 'package:msx/msx_tracker/msx_log_queue.dart';
import 'package:msx/msx_tracker/msx_log_recorder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('单条批次容量不足不重复提交，仍保留原事件等待重试', () async {
    var writes = 0;
    final recorder = MSXLogRecorder(
      onFailure: (_) {},
      persist: (_) async {
        writes++;
        throw MSXLogQueueFull();
      },
      persistBatch: (_) async {
        throw MSXLogQueueFull();
      },
    );
    try {
      expect(
        (await recorder.record({'name': 'full'})).status,
        MSXLogWriteStatus.bufferedForRetry,
      );
      expect(writes, 0);
      expect(recorder.bufferedCount, 1);
    } finally {
      await recorder.beginClear();
      await recorder.close();
    }
  });

  testWidgets('降级中途 I/O 失败提升等待者，取消超时并按原 ID 恢复', (tester) async {
    final release = Completer<void>();
    final saved = <String>[];
    final failures = <MSXLogWriteResult>[];
    var batches = 0, singles = 0;
    var failing = true;
    late Future<MSXLogWriteResult> extra, waiting;
    late MSXLogRecorder recorder;
    recorder = MSXLogRecorder(
      maxEvents: 3,
      onFailure: failures.add,
      persistBatch: (records) async {
        if (++batches == 1) {
          await release.future;
        } else if (failing) {
          // 批次已开始后填满入口并加入重要等待者，保留真实的降级/释放时序。
          if (batches == 2) {
            extra = recorder.record({'index': 3});
            waiting = recorder.record({'index': 4}, important: true);
            expect(recorder.waitingCount, 1);
          }
          throw MSXLogQueueFull();
        }
        saved.addAll(records.map((r) => r.id));
      },
      persist: (record) async {
        if (++singles == 2 && failing) {
          throw const FileSystemException('synthetic I/O');
        }
        saved.add(record.id);
      },
    );
    final pending = List.generate(3, (i) => recorder.record({'index': i}));
    try {
      release.complete();
      final results = await Future.wait(pending);
      await recorder.idle;
      expect(results.take(2).every((r) => r.isDurable), isTrue);
      expect(results.last.status, MSXLogWriteStatus.bufferedForRetry);
      expect((await extra).status, MSXLogWriteStatus.bufferedForRetry);
      expect(recorder.waitingCount, 0);
      final promoted = await waiting;
      expect(promoted.status, MSXLogWriteStatus.bufferedForRetry);
      await tester.pump(const Duration(seconds: 6));
      expect(
        failures.where((r) => r.failure == MSXLogFailure.waitTimeout),
        isEmpty,
      );
      failing = false;
      await recorder.retry();
      expect(saved, [
        ...results.map((r) => r.eventId),
        (await extra).eventId,
        promoted.eventId,
      ]);
      expect(recorder.bufferedCount, 0);
    } finally {
      if (!release.isCompleted) release.complete();
      await recorder.close();
    }
  });

  test('容量不足时先提交放得下的前缀，释放容量后恢复剩余事件', () async {
    final directory = await Directory.systemTemp.createTemp('log_capacity_');
    final queue = await MSXLogQueue.open(
        '${directory.path}/queue.sqlite', databaseFactoryFfi);
    final entered = Completer<void>();
    final release = Completer<void>();
    final accepted = <MSXBufferedLog>[];
    var singleWrites = 0;
    var batchWrites = 0;
    late int budget;
    final recorder = MSXLogRecorder(
      onFailure: (_) {},
      persist: (record) async {
        singleWrites++;
        await queue.enqueue(record, budget);
      },
      persistBatch: (records) async {
        batchWrites++;
        accepted.addAll(records);
        if (batchWrites == 1) {
          // 第一个写入在途期间形成真实的两条后续批次，容量仅够其中第一条。
          budget = records.single.bytes.length * 2;
          entered.complete();
          await release.future;
        }
        await queue.enqueueBatch(records, budget);
      },
    );
    try {
      final first = recorder
          .record({'name': 'first', 'timestamp': '2026-11-11T00:00:00.000'});
      await entered.future;
      final prefix = recorder
          .record({'name': 'first', 'timestamp': '2026-11-11T00:00:00.000'});
      final tail = recorder
          .record({'name': 'first', 'timestamp': '2026-11-11T00:00:00.000'});
      release.complete();
      expect((await first).isDurable, isTrue);
      expect((await prefix).isDurable, isTrue);
      expect((await tail).status, MSXLogWriteStatus.bufferedForRetry);
      await recorder.idle;
      expect(batchWrites, 2);
      expect(singleWrites, 2);
      expect(recorder.bufferedCount, 1);
      expect((await queue.readPending()).map((r) => r.id),
          [accepted[0].id, accepted[1].id]);
      final archived = (await queue.claim({'entry_type': 'base_info'}))!;
      await queue.acknowledge(archived.id);
      await recorder.retry();
      expect(recorder.bufferedCount, 0);
      expect((await queue.readPending()).single.id, accepted[2].id);
      expect(await queue.pendingCount, 1);
    } finally {
      await recorder.close();
      await queue.close();
      await directory.delete(recursive: true);
    }
  });

  test('真实存储错误不降级重放，保留缓冲并使用原 ID 重试', () async {
    final release = Completer<void>();
    var calls = 0;
    var singleWrites = 0;
    var failing = true;
    final attempts = <List<String>>[];
    final recorder = MSXLogRecorder(
      onFailure: (_) {},
      persist: (_) async {
        singleWrites++;
      },
      persistBatch: (records) async {
        calls++;
        attempts.add(records.map((r) => r.id).toList());
        if (calls == 1) await release.future;
        if (failing && calls > 1) {
          throw const FileSystemException('synthetic I/O failure');
        }
      },
    );
    final futures = List.generate(3, (i) => recorder.record({'index': i}));
    release.complete();
    final results = await Future.wait(futures);
    await recorder.idle;
    expect(results.first.isDurable, isTrue);
    expect(results.skip(1).every((r) => !r.isDurable), isTrue);
    expect(singleWrites, 0);
    expect(recorder.bufferedCount, 2);
    failing = false;
    await recorder.retry();
    expect(attempts.last, attempts[1]);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });
}
