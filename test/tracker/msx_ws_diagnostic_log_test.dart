import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_tracker/msx_ws_diagnostic_log.dart';

void main() {
  late DateTime time;
  late List<Map<String, dynamic>> saved;
  late MSXWsDiagnosticLog log;
  const state = {'action': 'connection_changed', 'is_connected': true};
  setUp(() {
    time = DateTime(2026, 11, 11);
    saved = [];
    log = MSXWsDiagnosticLog(write: saved.add, now: () => time);
  });

  test('重复状态每窗口只写首次，队列长度波动不会重复写盘', () {
    for (var i = 0; i < 100; i++) {
      log.record({...state, 'queue_size': i});
    }
    expect(saved, [
      {...state, 'queue_size': 0}
    ]);
    time = time.add(const Duration(seconds: 10));
    log.record(state);
    expect(saved, hasLength(3));
    expect(saved[1]['suppressed_count'], 99);
    expect(saved[1]['max_queue_size'], 99);
    expect(saved[1]['source_action'], 'connection_changed');
    expect(saved.last, state);
    log.close();
    expect(saved, hasLength(3));
  });

  test('真实连接状态、频道数量和前后台切换均完整保留', () {
    log.record(state);
    log.record({...state, 'is_connected': false});
    log.record(state);
    log.record({...state, 'channels_count': 3});
    log.record({'action': 'app_paused'});
    log.record({'action': 'app_resumed'});
    log.record({'action': 'app_paused'});
    expect(saved, hasLength(7));
    expect(saved.where((e) => e['action'] == 'diagnostic_suppressed'), isEmpty);
  });

  test('异常、重连尝试与业务消息不采样，异常后相同状态重新记录', () {
    log.record({'state': 'connecting'});
    log.record({'state': 'connecting'});
    for (final action in [
      'connection_error',
      'connect_failed',
      'connect_to_server',
      'balance'
    ]) {
      log.record({'action': action});
      log.record({'action': action});
      expect(saved.where((e) => e['action'] == action), hasLength(2));
    }
    log.record({'state': 'connecting'});
    expect(saved.where((e) => e['state'] == 'connecting'), hasLength(2));
    expect(
        saved.singleWhere(
            (e) => e['action'] == 'diagnostic_suppressed')['suppressed_count'],
        1);
  });

  test('每实例独立，释放输出剩余汇总且不会残留计时器或重复输出', () {
    final another = MSXWsDiagnosticLog(write: saved.add, now: () => time);
    for (final instance in [log, another]) {
      instance.record(state);
      instance.record(state);
      instance.close();
      instance.close();
      instance.record(state);
    }
    expect(saved, hasLength(4));
    expect(saved.where((e) => e['suppressed_count'] == 1), hasLength(2));
  });

  test('时间回拨不吞记录，汇总只包含计数与已知来源元数据', () {
    log.record({
      ...state,
      'type': 'rwaFutures',
      'is_user': true,
      'token': 'synthetic-private'
    });
    log.record({...state, 'type': 'rwaFutures', 'is_user': true});
    time = time.subtract(const Duration(seconds: 1));
    log.record(state);
    expect(saved, hasLength(3));
    expect(saved[1]['type'], 'rwaFutures');
    expect(saved[1].containsKey('token'), isFalse);
    expect(saved[1]['first_at'], DateTime(2026, 11, 11).toIso8601String());
  });
}
