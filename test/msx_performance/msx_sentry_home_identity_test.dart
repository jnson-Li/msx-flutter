import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:sentry/sentry.dart';

// 使用真实 SDK 序列化验证身份归属；不访问网络、不记录真实 UID 或 IP。
class IdentityTransport implements Transport {
  Completer<SentryEnvelope> next = Completer<SentryEnvelope>();
  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    final pending = next;
    next = Completer<SentryEnvelope>();
    pending.complete(envelope);
    return envelope.header.eventId;
  }
}

Future<Map<String, dynamic>> decodeEvent(Future<SentryEnvelope> pending) async {
  final envelope = await pending.timeout(const Duration(seconds: 5));
  return jsonDecode(utf8.decode(await envelope.items.single.dataFactory()))
      as Map<String, dynamic>;
}

void main() {
  const endpoint = '/ex/app/public/banner/list';
  late IdentityTransport transport;
  late MSXSentryHomePerformance performance;
  String? uid;

  setUp(() async {
    uid = null;
    transport = IdentityTransport();
    await Sentry.init((options) {
      MSXSentryHomePerformance.configureOptions(options,
          dsn: 'https://public@example.invalid/1', rate: '1');
      options.transport = transport;
    });
    performance = MSXSentryHomePerformance(
      enabled: () => Sentry.isEnabled,
      startTransaction: () => Sentry.startTransaction('/main/home', 'ui.load'),
      userIdProvider: () => uid,
    );
  });
  tearDown(Sentry.close);

  Future<Map<String, dynamic>> visit() {
    final pending = transport.next.future;
    final load = performance.begin()!;
    load.firstFrame();
    performance.request(endpoint, 'GET')!.finish(status: 200);
    load.finish('settled');
    return decodeEvent(pending);
  }

  test('游客不带 UID，只请求 Sentry 推断出口 IP', () async {
    final event = await visit();
    expect(event['user'], {'ip_address': '{{auto}}'});
    expect(event['tags']['login_state'], 'anonymous');
    expect(event['tags'].containsKey('uid'), isFalse);
    expect(event['spans'].single['tags'].containsKey('uid'), isFalse);
  });

  test('登录及登录后刷新：根记录、接口均带相同 UID，保留精确毫秒指标', () async {
    uid = '10001';
    for (var i = 0; i < 2; i++) {
      final event = await visit();
      expect(event['user'], {'id': '10001', 'ip_address': '{{auto}}'});
      expect(event['tags']['uid'], '10001');
      expect(event['tags']['login_state'], 'authenticated');
      expect(event['spans'].single['tags']['uid'], '10001');
      expect(event['measurements']['home.first_frame']['unit'], 'millisecond');
      expect(event['measurements']['home.http_last_complete']['unit'],
          'millisecond');
    }
  });

  test('退出登录不复用上一个 UID，忽略可能存在的全局身份', () async {
    uid = '10001';
    await visit();
    await Sentry.configureScope((scope) => scope
        .setUser(SentryUser(id: 'stale', email: 'fixture@example.invalid')));
    uid = null;
    final event = await visit();
    expect(event['user'], {'ip_address': '{{auto}}'});
    expect(event['tags'].containsKey('uid'), isFalse);
    expect(event['spans'].single['tags'].containsKey('uid'), isFalse);
  });

  test('旧请求迟到及切换账号，不把旧加载归到新账号', () async {
    uid = '10001';
    final pending = transport.next.future;
    final old = performance.begin()!;
    final request = performance.request(endpoint, 'GET')!;
    uid = '10002';
    old.finish('identity_changed');
    request.finish(status: 200);
    final oldEvent = await decodeEvent(pending);
    expect(oldEvent['user']['id'], '10001');
    expect(oldEvent['spans'].single['tags']['uid'], '10001');
    final current = await visit();
    expect(current['user']['id'], '10002');
    expect(current['spans'].single['tags']['uid'], '10002');
  });

  test('登录事件尚未到达时，新账号的请求不能进入旧账号的加载记录', () async {
    uid = '10001';
    final pending = transport.next.future;
    performance.begin()!.firstFrame();
    uid = '10002';
    expect(performance.request(endpoint, 'GET'), isNull);
    final event = await decodeEvent(pending);
    expect(event['tags']['outcome'], 'identity_changed');
    expect(event['user']['id'], '10001');
  });
}
