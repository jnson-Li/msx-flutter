import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:sentry/sentry.dart';

// 替换真正的传输层，验证 SDK 的序列化事件，测试绝不访问 Sentry 服务。
class MemoryTransport implements Transport {
  final transactions = <SentryEnvelope>[];
  final sent = Completer<void>();
  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    transactions.add(envelope);
    if (!sent.isCompleted) sent.complete();
    return envelope.header.eventId;
  }
}

void main() {
  tearDown(Sentry.close);

  test('实际 SDK 初始化、父子事件和安全配置可用，不安装全局错误采集', () async {
    final transport = MemoryTransport();
    late SentryOptions configured;
    await Sentry.init((options) {
      configured = options;
      MSXSentryHomePerformance.configureOptions(options,
          dsn: 'https://public@example.invalid/1',
          rate: '1',
          release: 'msx@test',
          environment: 'qa');
      options.transport = transport;
    });
    expect(Sentry.isEnabled, isTrue);
    expect(configured.integrations.whereType<IsolateErrorIntegration>(),
        isEmpty);
    expect(configured.sendDefaultPii, isFalse);
    expect(configured.maxBreadcrumbs, 0);
    expect(configured.tracePropagationTargets, isEmpty);
    expect(await configured.beforeSend!(SentryEvent(), Hint()), isNull);

    final load = MSXSentryHomePerformance.instance.begin()!;
    load.firstFrame();
    MSXSentryHomePerformance.instance
        .request('/ex/app/public/banner/list', 'GET')!
        .finish(status: 200);
    load.finish('settled');
    await transport.sent.future.timeout(const Duration(seconds: 5));
    final envelope = transport.transactions.single;
    // envelope item 的 JSON 必须包含父 transaction、HTTP 子 span 和毫秒指标。
    final bytes = await envelope.items.single.dataFactory();
    final event = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    expect(event['transaction'], '/main/home');
    expect(event['tags']['page.path'], '/main/home');
    expect(
        event['measurements'].keys,
        containsAll([
          'business.first_screen',
          'business_data_ready',
          'business.render'
        ]));
    expect(event['measurements']['business.render']['unit'], 'millisecond');
    expect(event['measurements']['business_first_screen'],
        event['measurements']['business.first_screen']);
    expect(event['measurements']['business_render'],
        event['measurements']['business.render']);
    expect(event['environment'], 'qa');
    expect(event['release'], 'msx@test');
    expect(event['measurements']['home.first_frame']['unit'], 'millisecond');
    expect(
        event['spans'].single['description'], 'GET /ex/app/public/banner/list');
    expect(event['user'], {'ip_address': '{{auto}}'});
    expect(event['measurements'], isNot(contains('business.resource_load')));
    expect(event['data'], isNot(contains('resource_count')));
    expect(event['spans'].any((dynamic span) => span['op'] == 'resource.load'),
        isFalse);
    expect(event['request'], isNull);
  });

  test('零采样不会向传输层发送性能事件', () async {
    final transport = MemoryTransport();
    await Sentry.init((options) {
      MSXSentryHomePerformance.configureOptions(options,
          dsn: 'https://public@example.invalid/1', rate: '0');
      options.transport = transport;
    });
    final load = MSXSentryHomePerformance.instance.begin()!;
    load.firstFrame();
    load.finish('settled');
    await Sentry.close();
    expect(transport.transactions, isEmpty);
  });
}
