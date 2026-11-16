import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';

import 'support/msx_quota_index_socket_support.dart';

/// 让真实事件队列跑几轮。取消订阅返回的 Future 属于根 zone，
/// fakeAsync 的 flushMicrotasks 推不动它，所以这组用例使用真实异步，不依赖定时器。
Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  tearDown(() {
    // 环境切换闸门是进程级静态状态，每个用例结束后恢复，避免影响其他用例。
    MSXEnvironmentSwitchGate.blocked = false;
  });

  group('MSXQuotaIndexWsSession 停止与异常上报', () {
    test('停止时退订发送失败只上报，连接仍会被关闭', () async {
      final harness = IndexSocketHarness();
      await harness.session.start();
      final transport = harness.transports.single;
      transport.sendError = StateError('send');

      await harness.session.stop();

      expect(harness.errors, ['三大指数行情退订失败 type=StateError']);
      expect(transport.closed, isTrue);
    });

    test('停止时取消订阅失败只上报，连接仍会被关闭', () async {
      final harness = IndexSocketHarness();
      await harness.session.start();
      final transport = harness.transports.single;
      transport.cancelError = StateError('cancel');

      await harness.session.stop();

      expect(harness.errors, ['三大指数行情订阅关闭失败 type=StateError']);
      expect(transport.closed, isTrue);
    });

    test('停止时关闭连接失败只上报，推送流照常结束', () async {
      final harness = IndexSocketHarness();
      var ticksDone = false;
      harness.session.ticks.listen((_) {}, onDone: () => ticksDone = true);
      await harness.session.start();
      harness.transports.single.closeError = StateError('close');

      await harness.session.stop();
      await _settle();

      expect(harness.errors, ['三大指数行情连接关闭失败 type=StateError']);
      expect(ticksDone, isTrue);
    });

    test('重复停止只退订一次，重复启动只连接一次，停止后不能再启动', () async {
      final harness = IndexSocketHarness();

      await harness.session.start();
      await harness.session.start();
      expect(harness.connects, 1);
      expect(harness.transports.single.count('subscribe'), 1);

      await harness.session.stop();
      await harness.session.stop();
      expect(harness.transports.single.count('unsubscribe'), 1);
      expect(harness.transports.single.closeCalls, 1);

      await harness.session.start();
      expect(harness.connects, 1);
    });

    test('断线重连过程中关闭旧连接失败，同样只上报', () async {
      final harness = IndexSocketHarness();
      await harness.session.start();
      final first = harness.transports.single;
      first.cancelError = StateError('cancel');
      first.closeError = StateError('close');

      first.addError(StateError('read'));
      await _settle();

      expect(
        harness.errors,
        unorderedEquals([
          '三大指数行情读取失败 type=StateError',
          '三大指数行情订阅关闭失败 type=StateError',
          '三大指数行情连接关闭失败 type=StateError',
        ]),
      );
      await harness.session.stop();
    });
  });

  group('MSXQuotaIndexWsSession 环境切换', () {
    test('闸门已关闭时启动不发起连接', () async {
      MSXEnvironmentSwitchGate.blocked = true;
      final harness = IndexSocketHarness();

      await harness.session.start();
      await _settle();

      expect(harness.connects, 0);
      expect(harness.errors, isEmpty);
    });

    test('只是闸门被置为关闭、没有触发关闭回调时，重连到期也不再连接', () async {
      final harness = IndexSocketHarness(
        reconnectAfter: const Duration(milliseconds: 10),
      );
      await harness.session.start();
      expect(harness.connects, 1);

      // 直接置位而不调用 suspend：会话没有被通知关闭，只能靠重连前的闸门检查拦住。
      MSXEnvironmentSwitchGate.blocked = true;
      harness.transports.single.addError(StateError('read'));
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(harness.connects, 1);
      await harness.session.stop();
    });

    test('停止后再发生环境切换，不会重复关闭已经停止的连接', () async {
      final harness = IndexSocketHarness();
      await harness.session.start();
      final transport = harness.transports.single;
      await harness.session.stop();
      expect(transport.closeCalls, 1);

      MSXEnvironmentSwitchGate.suspend();
      await _settle();

      expect(transport.closeCalls, 1);
    });

    test('环境切换时关闭已连接的行情，之后不再重连', () async {
      final harness = IndexSocketHarness();
      await harness.session.start();
      final transport = harness.transports.single;

      MSXEnvironmentSwitchGate.suspend();
      await _settle();

      expect(transport.closed, isTrue);
      expect(harness.connects, 1);
      expect(harness.errors, isEmpty);
    });

    test('环境切换时连接还在握手，握手完成后立刻关闭且不订阅', () async {
      final harness = IndexSocketHarness();
      final pending = Completer<FakeIndexTransport>();
      harness.script.add(() => pending.future);
      final starting = harness.session.start();

      MSXEnvironmentSwitchGate.suspend();
      final late = harness.newTransport();
      pending.complete(late);
      // start() 要等握手完成才返回，所以必须先完成握手再等它。
      await starting;
      await _settle();

      expect(late.closed, isTrue);
      expect(late.sent, isEmpty);
      expect(harness.connects, 1);
    });

    test('环境切换关闭时订阅取消和连接关闭失败只上报', () async {
      final harness = IndexSocketHarness();
      await harness.session.start();
      final transport = harness.transports.single;
      transport.cancelError = StateError('cancel');
      transport.closeError = StateError('close');

      MSXEnvironmentSwitchGate.suspend();
      await _settle();

      expect(
        harness.errors,
        unorderedEquals([
          '三大指数行情订阅关闭失败 type=StateError',
          '三大指数行情连接关闭失败 type=StateError',
        ]),
      );
    });
  });
}
