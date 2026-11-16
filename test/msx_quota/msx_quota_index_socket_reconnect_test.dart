import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/msx_quota_index_socket_support.dart';

const Duration _reconnectAfter = Duration(seconds: 2);

void main() {
  group('MSXQuotaIndexWsSession 连接失败与重连', () {
    test('连接失败时上报，并在间隔后重新连接再订阅', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();
        harness.script.add(() => Future.error(StateError('boom')));

        harness.session.start();
        async.flushMicrotasks();

        expect(harness.errors, ['三大指数行情连接失败 type=StateError']);
        expect(harness.connects, 1);

        async.elapse(_reconnectAfter);
        async.flushMicrotasks();

        expect(harness.connects, 2);
        expect(harness.transports.single.count('subscribe'), 1);
        harness.session.stop();
        async.flushMicrotasks();
      });
    });

    test('停止之后才返回的连接失败不再上报，也不重连', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();
        final pending = Completer<FakeIndexTransport>();
        harness.script.add(() => pending.future);

        harness.session.start();
        async.flushMicrotasks();
        harness.session.stop();
        async.flushMicrotasks();
        pending.completeError(StateError('late'));
        async.elapse(const Duration(seconds: 10));
        async.flushMicrotasks();

        expect(harness.errors, isEmpty);
        expect(harness.connects, 1);
      });
    });

    test('停止之后才返回的连接会被关闭，不订阅也不保留', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();
        final pending = Completer<FakeIndexTransport>();
        harness.script.add(() => pending.future);

        harness.session.start();
        async.flushMicrotasks();
        harness.session.stop();
        async.flushMicrotasks();
        final late = harness.newTransport();
        pending.complete(late);
        async.flushMicrotasks();

        expect(late.closed, isTrue);
        expect(late.sent, isEmpty);
        expect(harness.errors, isEmpty);
        async.elapse(const Duration(seconds: 100));
        expect(late.sent, isEmpty);
      });
    });

    test('地址为空时不发起连接，补上地址后下一轮重连成功', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness(url: '  ');

        harness.session.start();
        async.flushMicrotasks();
        async.elapse(_reconnectAfter);
        async.flushMicrotasks();
        expect(harness.connects, 0);

        harness.url = 'wss://example.test/ws';
        async.elapse(_reconnectAfter);
        async.flushMicrotasks();

        expect(harness.connects, 1);
        expect(harness.transports.single.count('subscribe'), 1);
        harness.session.stop();
        async.flushMicrotasks();
      });
    });

    test('读流出错时上报、关闭旧连接并重连', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();

        harness.session.start();
        async.flushMicrotasks();
        final first = harness.transports.single;
        first.addError(StateError('read'));
        async.flushMicrotasks();

        expect(harness.errors, ['三大指数行情读取失败 type=StateError']);
        expect(first.closed, isTrue);

        async.elapse(_reconnectAfter);
        async.flushMicrotasks();

        expect(harness.transports, hasLength(2));
        expect(harness.transports.last.count('subscribe'), 1);
        harness.session.stop();
        async.flushMicrotasks();
      });
    });

    test('同一条连接多次出错或关闭，只重连一次', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();

        harness.session.start();
        async.flushMicrotasks();
        final first = harness.transports.single;
        first.addError(StateError('one'));
        first.addError(StateError('two'));
        first.close();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 20));
        async.flushMicrotasks();

        expect(harness.connects, 2);
        expect(harness.transports, hasLength(2));
        harness.session.stop();
        async.flushMicrotasks();
      });
    });

    test('停止后重连定时器到期不再发起连接', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();

        harness.session.start();
        async.flushMicrotasks();
        harness.transports.single.close();
        async.flushMicrotasks();
        harness.session.stop();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 20));
        async.flushMicrotasks();

        expect(harness.connects, 1);
      });
    });

    test('重连后只保留新连接上的一个 ping 定时器', () {
      fakeAsync((async) {
        final harness = IndexSocketHarness();

        harness.session.start();
        async.flushMicrotasks();
        final first = harness.transports.single;
        async.elapse(const Duration(seconds: 30));
        expect(first.count('ping'), 1);

        first.close();
        async.flushMicrotasks();
        async.elapse(_reconnectAfter);
        async.flushMicrotasks();
        final second = harness.transports.last;
        expect(second.count('subscribe'), 1);

        // 新连接的 ping 从重连成功那一刻重新计时，旧连接不再收到 ping。
        async.elapse(const Duration(seconds: 29));
        expect(second.count('ping'), 0);
        async.elapse(const Duration(seconds: 1));
        expect(second.count('ping'), 1);
        async.elapse(const Duration(seconds: 30));
        expect(second.count('ping'), 2);
        expect(first.count('ping'), 1);
        harness.session.stop();
        async.flushMicrotasks();
      });
    });
  });
}
