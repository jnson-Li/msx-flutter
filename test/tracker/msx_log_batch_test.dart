import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_log_file_store.dart';
import 'package:msx/msx_tracker/msx_log_queue.dart';
import 'package:msx/msx_tracker/msx_log_recorder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('批次上限必须为正，配置较小批次时按上限提交', () async {
    for (final size in [0, -1]) {
      expect(
          () => MSXLogRecorder(
                maxBatchEvents: size,
                persist: (_) async {},
                onFailure: (_) {},
              ),
          throwsArgumentError);
    }
    final gate = Completer<void>();
    final sizes = <int>[];
    final recorder = MSXLogRecorder(
      maxBatchEvents: 2,
      persist: (_) async {},
      persistBatch: (records) async {
        sizes.add(records.length);
        if (sizes.length == 1) await gate.future;
      },
      onFailure: (_) {},
    );
    final results = List.generate(6, (i) => recorder.record({'index': i}));
    gate.complete();
    expect((await Future.wait(results)).every((r) => r.isDurable), isTrue);
    expect(sizes, [1, 2, 2, 1]);
    await recorder.close();
  });

  test('41 条突发日志合并为 3 次提交，未提交前不确认持久化', () async {
    final gate = Completer<void>();
    final batches = <List<String>>[];
    var completions = 0;
    final recorder = MSXLogRecorder(
      persist: (_) async => fail('应走批量入口'),
      persistBatch: (records) async {
        batches.add(records.map((e) => e.id).toList());
        if (batches.length == 1) await gate.future;
      },
      onFailure: (_) => fail('正常写入不应失败'),
    );
    final futures = List.generate(
        41,
        (i) => recorder.record({'index': i}).then((r) {
              completions++;
              return r;
            }));
    expect(batches.map((b) => b.length), [1]);
    expect(completions, 0);
    gate.complete();
    final results = await Future.wait(futures);
    expect(batches.map((b) => b.length), [1, 20, 20]);
    expect(batches.expand((b) => b).toSet(), hasLength(41));
    expect(results.every((r) => r.isDurable), isTrue);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  test('批次失败不冒充持久化，重试使用同一 ID；入口仍有界', () async {
    final gate = Completer<void>();
    final attempts = <List<String>>[];
    var failing = true;
    final recorder = MSXLogRecorder(
      maxEvents: 3,
      persist: (_) async => fail('应走批量入口'),
      persistBatch: (records) async {
        attempts.add(records.map((e) => e.id).toList());
        if (attempts.length == 1) await gate.future;
        if (failing && attempts.length > 1) {
          throw StateError('synthetic storage failure');
        }
      },
      onFailure: (_) {},
    );
    final futures = List.generate(3, (i) => recorder.record({'index': i}));
    expect((await recorder.record({'index': 4})).failure, MSXLogFailure.busy);
    gate.complete();
    final results = await Future.wait(futures);
    await recorder.idle;
    expect(results.first.isDurable, isTrue);
    expect(
        results
            .skip(1)
            .every((r) => r.status == MSXLogWriteStatus.bufferedForRetry),
        isTrue);
    expect(recorder.bufferedCount, 2);
    failing = false;
    await recorder.retry();
    expect(attempts.last, attempts[1]);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  test('清理等待在途批次结束，不把已取消事件报告为持久化成功', () async {
    final gate = Completer<void>();
    final recorder = MSXLogRecorder(
      persist: (_) async {},
      persistBatch: (_) => gate.future,
      onFailure: (_) {},
    );
    final first = recorder.record({'name': 'first'});
    final second = recorder.record({'name': 'second'});
    final clearing = recorder.beginClear();
    expect((await first).failure, MSXLogFailure.cleared);
    expect((await second).failure, MSXLogFailure.cleared);
    gate.complete();
    await clearing;
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  group('SQLite 批次', () {
    sqfliteFfiInit();
    late Directory directory;
    late MSXLogQueue queue;
    setUp(() async {
      directory = await Directory.systemTemp.createTemp('msx_log_batch_');
      queue = await MSXLogQueue.open(
          '${directory.path}/queue.sqlite', databaseFactoryFfi);
    });
    tearDown(() async {
      await queue.close();
      await directory.delete(recursive: true);
    });
    MSXBufferedLog event(String name) =>
        MSXBufferedLog({'name': name}, DateTime.now());

    test('整批提交重开可恢复，同批重复及已归档 ID 均不重复计费', () async {
      final first = event('first');
      final second = event('second');
      final budget = first.bytes.length + second.bytes.length;
      await queue.enqueueBatch([first, first, second], budget);
      await queue.close();
      queue = await MSXLogQueue.open(
          '${directory.path}/queue.sqlite', databaseFactoryFfi);
      expect(
          (await queue.readPending()).map((r) => r.id), [first.id, second.id]);
      await queue.enqueueBatch([first, second], budget);
      final batch = (await queue.claim({'entry_type': 'base_info'}))!;
      await queue.acknowledge(batch.id);
      await queue.enqueueBatch([first, second], budget);
      expect(await queue.pendingCount, 0);
      await queue.enqueue(event('third'), budget);
      expect(await queue.pendingCount, 1);
    });

    test('预算超限整批回滚，原队列和容量计数不变', () async {
      final first = event('first');
      final second = event('second');
      final third = event('third');
      final budget = first.bytes.length + second.bytes.length;
      await queue.enqueue(first, budget);
      await expectLater(queue.enqueueBatch([second, third], budget),
          throwsA(isA<MSXLogQueueFull>()));
      expect((await queue.readPending()).map((r) => r.id), [first.id]);
      await queue.enqueue(second, budget);
      expect(await queue.pendingCount, 2);
    });
  });
}
