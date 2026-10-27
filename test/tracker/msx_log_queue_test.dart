import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_log_file_store.dart';
import 'package:msx/msx_tracker/msx_log_queue.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory directory;
  late MSXLogQueue queue;
  const budget = 20 * 1024 * 1024;
  const base = {'entry_type': 'base_info'};
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('msx_queue_');
    queue = await MSXLogQueue.open(
        p.join(directory.path, 'queue.sqlite'), databaseFactoryFfi);
  });
  tearDown(() async {
    await queue.close();
    await directory.delete(recursive: true);
  });

  test('真实 SQLite 关闭重开后恢复已提交事件和同一归档批次', () async {
    final record = MSXBufferedLog({'name': 'durable'}, DateTime.now());
    await queue.enqueue(record, budget);
    final claimed = (await queue.claim(base))!;
    await queue.close();
    queue = await MSXLogQueue.open(
        p.join(directory.path, 'queue.sqlite'), databaseFactoryFfi);
    final recovered = (await queue.claim(base))!;
    expect(recovered.id, claimed.id);
    expect(recovered.path, claimed.path);
    expect(recovered.encode(), claimed.encode());
    await queue.acknowledge(recovered.id);
    expect(await queue.pendingCount, 0);
  });

  test('入队与归档确认均可幂等重试，不重复日志', () async {
    final record = MSXBufferedLog({'name': 'once'}, DateTime.now());
    await queue.enqueue(record, budget);
    await queue.enqueue(record, budget);
    expect(await queue.pendingCount, 1);
    final batch = (await queue.claim(base))!;
    await queue.acknowledge(batch.id);
    await queue.acknowledge(batch.id);
    await queue.enqueue(record, budget);
    expect(await queue.pendingCount, 0);
  });

  test('普通批次有界，超过 256KB 的单条事件独占归档，不丢弃', () async {
    final large = MSXBufferedLog({'payload': 'x' * 300000}, DateTime.now());
    final small = MSXBufferedLog({'name': 'small'}, DateTime.now());
    await queue.enqueue(large, budget);
    await queue.enqueue(small, budget);
    final first = (await queue.claim(base))!;
    expect(first.records.single.id, large.id);
    expect(first.encode().length, greaterThan(MSXLogFileStore.segmentBytes));
    await queue.acknowledge(first.id);
    final second = (await queue.claim(base))!;
    expect(second.records.single.id, small.id);
  });

  test('待归档队列达到预算时拒绝新事务，已有事件仍可恢复', () async {
    final first = MSXBufferedLog({'name': 'first'}, DateTime.now());
    await queue.enqueue(first, first.bytes.length);
    await expectLater(
        queue.enqueue(MSXBufferedLog({'name': 'second'}, DateTime.now()),
            first.bytes.length),
        throwsA(isA<MSXLogQueueFull>()));
    expect(await queue.pendingCount, 1);
    expect((await queue.readPending()).single.id, first.id);
  });

  test('容量计数随幂等确认和清空原子更新，后续事件可继续入队', () async {
    final first = MSXBufferedLog({'name': 'first'}, DateTime.now());
    final second = MSXBufferedLog({'name': 'next'}, DateTime.now());
    final capacity = first.bytes.length;
    await queue.enqueue(first, capacity);
    final batch = (await queue.claim(base))!;
    await queue.acknowledge(batch.id);
    await queue.acknowledge(batch.id);
    await queue.enqueue(second, capacity);
    await expectLater(queue.enqueue(first, capacity), completes);
    expect(await queue.pendingCount, 1); // 已归档 ID 的重试不增加用量。
    await queue.clear();
    await queue.enqueue(first, capacity);
    expect(await queue.pendingCount, 1);
    await expectLater(
        queue.enqueue(second, capacity), throwsA(isA<MSXLogQueueFull>()));
  });

  test('跨小时独立批次，归档 JSON 保留基础信息与已脱敏事件', () async {
    final time = DateTime.now();
    await queue.enqueue(
        MSXBufferedLog({'password': 'fixture', 'name': 'first'}, time), budget);
    await queue.enqueue(
        MSXBufferedLog({'name': 'second'}, time.add(const Duration(hours: 1))),
        budget);
    final batch = (await queue.claim(base))!;
    final decoded = jsonDecode(utf8.decode(batch.encode())) as List;
    expect(decoded.length, 2);
    expect(decoded.first['entry_type'], 'base_info');
    expect(decoded.last['password'], '[REDACTED]');
    expect(await queue.protectedPaths(), {batch.path});
    await queue.acknowledge(batch.id);
    expect((await queue.claim(base))!.path, isNot(batch.path));
  });

  test('最终归档边界遮蔽通用 account 和 key 并省略响应正文', () async {
    final legacy = MSXBufferedLog.encoded(
      'legacy-id',
      DateTime.now(),
      Uint8List.fromList(utf8.encode(jsonEncode({
        'account': 'private-account',
        'key': 'private-key',
        'response_body': {'message': 'private-response'},
        'name': 'safe',
      }))),
    );
    final decoded = jsonDecode(utf8.decode(MSXLogArchiveBatch(
      'batch',
      'path',
      jsonEncode({'key': 'base-key', 'response': {'secret': 'body'}}),
      [legacy],
    ).encode())) as List;

    expect(decoded.first['key'], '[REDACTED]');
    expect(decoded.first, isNot(contains('response')));
    expect(decoded.last['account'], '[REDACTED]');
    expect(decoded.last['key'], '[REDACTED]');
    expect(decoded.last, isNot(contains('response_body')));
    expect(decoded.last['name'], 'safe');
  });
}
