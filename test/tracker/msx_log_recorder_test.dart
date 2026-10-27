import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_log_recorder.dart';

void main() {
  testWidgets('重要事件等待容量，普通事件明确 busy，已接收事件不被覆盖', (tester) async {
    final gate = Completer<void>();
    final saved = <String>[];
    final failures = <MSXLogWriteResult>[];
    final recorder = MSXLogRecorder(
        maxEvents: 1,
        onFailure: failures.add,
        persist: (record) async {
          if (saved.isEmpty) await gate.future;
          saved.add(record.id);
        });
    final first = recorder.record({'name': 'first'});
    var importantDone = false;
    final important = recorder.record({'name': 'important'}, important: true)
      ..then((_) => importantDone = true);
    final ordinary = await recorder.record({'name': 'ordinary'});
    expect(ordinary.failure, MSXLogFailure.busy);
    await tester.pump();
    expect(importantDone, isFalse);
    expect(recorder.waitingCount, 1);
    gate.complete();
    await tester.pump();
    expect((await first).isDurable, isTrue);
    expect((await important).isDurable, isTrue);
    expect(saved.length, 2);
    expect(recorder.bufferedCount, 0);
    expect(failures.single.failure, MSXLogFailure.busy);
    await recorder.close();
  });

  testWidgets('等待超时和等待队列超限明确失败，等待内存有界', (tester) async {
    final gate = Completer<void>();
    final recorder = MSXLogRecorder(
        maxEvents: 1,
        maxWaiters: 1,
        waitTimeout: const Duration(seconds: 1),
        onFailure: (_) {},
        persist: (_) => gate.future);
    final first = recorder.record({'name': 'first'});
    final waiting = recorder.record({'name': 'waiting'}, important: true);
    final excess = await recorder.record({'name': 'excess'}, important: true);
    expect(excess.failure, MSXLogFailure.busy);
    await tester.pump(const Duration(seconds: 1));
    expect((await waiting).failure, MSXLogFailure.waitTimeout);
    expect(recorder.waitingCount, 0);
    gate.complete();
    await tester.pump();
    expect((await first).isDurable, isTrue);
    await recorder.close();
  });

  test('存储失败只返回缓冲状态，重试保留相同事件 ID', () async {
    var failing = true;
    final attempts = <String>[];
    final recorder = MSXLogRecorder(
        onFailure: (_) {},
        persist: (record) async {
          attempts.add(record.id);
          if (failing) throw StateError('mock storage failure');
        });
    final result =
        await recorder.record({'name': 'important'}, important: true);
    await recorder.idle;
    expect(result.status, MSXLogWriteStatus.bufferedForRetry);
    expect(result.isDurable, isFalse);
    expect(recorder.bufferedCount, 1);
    failing = false;
    await recorder.retry();
    expect(attempts, [result.eventId, result.eventId]);
    expect(recorder.bufferedBytes, 0);
    await recorder.close();
  });

  test('失败观察者覆盖未等待的普通日志，编码和大小错误不冒充成功', () async {
    final failures = <MSXLogWriteResult>[];
    final recorder = MSXLogRecorder(
        maxEventBytes: 512, onFailure: failures.add, persist: (_) async {});
    final invalid = await recorder.record({'bad': Object()});
    final large = await recorder.record({'payload': 'x' * 600});
    await recorder.idle;
    expect(invalid.failure, MSXLogFailure.encoding);
    expect(large.failure, MSXLogFailure.tooLarge);
    expect(failures.length, 2);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  test('超限仅持久化精简诊断，关联原事件且不保存原文', () async {
    final saved = <Map<String, dynamic>>[];
    final recorder = MSXLogRecorder(
        maxEventBytes: 512,
        onFailure: (_) {},
        persist: (record) async {
          saved.add(
              jsonDecode(utf8.decode(record.bytes)) as Map<String, dynamic>);
        });
    final result = await recorder.record({'payload': 'private-fixture' * 100});
    await recorder.idle;
    expect(result.failure, MSXLogFailure.tooLarge);
    final diagnostic = saved.single;
    expect(diagnostic['event_type'], 'log_write_failure');
    expect(diagnostic['source_event_id'], result.eventId);
    expect(diagnostic['reason'], 'tooLarge');
    expect(diagnostic['encoded_bytes'], greaterThan(512));
    expect(diagnostic['limit_bytes'], 512);
    expect(DateTime.tryParse(diagnostic['timestamp'] as String), isNotNull);
    expect(jsonEncode(diagnostic), isNot(contains('private-fixture')));
    await recorder.close();
  });

  test('诊断写入失败不递归，恢复后重试同一条诊断', () async {
    var failing = true;
    final attempts = <String>[];
    final failures = <MSXLogWriteResult>[];
    final recorder = MSXLogRecorder(
        maxEventBytes: 512,
        onFailure: failures.add,
        persist: (record) async {
          attempts.add(record.id);
          if (failing) throw StateError('mock disk failure');
        });
    await recorder.record({'payload': 'x' * 600});
    await recorder.idle;
    expect(attempts.length, 1);
    expect(recorder.bufferedCount, 1);
    expect(failures.map((r) => r.failure),
        containsAll([MSXLogFailure.tooLarge, MSXLogFailure.storage]));
    failing = false;
    await recorder.retry();
    expect(attempts.length, 2);
    expect(attempts.first, attempts.last);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  test('诊断自身超过配置上限时报告失败且不递归', () async {
    final failures = <MSXLogWriteResult>[];
    var writes = 0;
    final recorder = MSXLogRecorder(
        maxEventBytes: 1,
        onFailure: failures.add,
        persist: (_) async {
          writes++;
        });
    expect((await recorder.record({'name': 'event'})).failure,
        MSXLogFailure.tooLarge);
    expect(writes, 0);
    expect(failures.length, 2);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  testWidgets('连续超限诊断受等待容量约束，不扩张为无界队列', (tester) async {
    final gate = Completer<void>();
    var writes = 0;
    final failures = <MSXLogWriteResult>[];
    final recorder = MSXLogRecorder(
        maxEventBytes: 512,
        maxEvents: 1,
        maxWaiters: 1,
        onFailure: failures.add,
        persist: (_) async {
          await gate.future;
          writes++;
        });
    final first = recorder.record({'name': 'normal'});
    for (var i = 0; i < 10; i++) {
      expect((await recorder.record({'payload': 'x' * 600})).failure,
          MSXLogFailure.tooLarge);
    }
    expect(recorder.bufferedCount, 1);
    expect(recorder.waitingCount, 1);
    expect(failures.where((r) => r.failure == MSXLogFailure.busy).length, 9);
    gate.complete();
    await tester.pump();
    expect((await first).isDurable, isTrue);
    expect(writes, 2);
    await recorder.close();
  });

  testWidgets('主动清空取消等待者，关闭后明确拒绝新事件', (tester) async {
    final gate = Completer<void>();
    final recorder = MSXLogRecorder(
        maxEvents: 1, onFailure: (_) {}, persist: (_) => gate.future);
    final writing = recorder.record({'name': 'writing'});
    final waiting = recorder.record({'name': 'waiting'}, important: true);
    final clear = recorder.beginClear();
    gate.complete();
    await tester.pump();
    await clear;
    expect((await writing).failure, MSXLogFailure.cleared);
    expect((await waiting).failure, MSXLogFailure.cleared);
    expect((await recorder.record({'name': 'closed'})).failure,
        MSXLogFailure.closed);
    expect(recorder.bufferedCount, 0);
    await recorder.close();
  });

  test('持久化完成回调中再次记录不会遗留在无人处理的队列', () async {
    late MSXLogRecorder recorder;
    Future<MSXLogWriteResult>? second;
    var saved = 0;
    recorder = MSXLogRecorder(
        onFailure: (_) {},
        persist: (_) async {
          saved++;
        },
        onPersisted: () {
          if (saved == 1) second = recorder.record({'name': 'second'});
        });
    await recorder.record({'name': 'first'});
    await recorder.idle;
    expect((await second!).isDurable, isTrue);
    expect(saved, 2);
    await recorder.close();
  });
}
