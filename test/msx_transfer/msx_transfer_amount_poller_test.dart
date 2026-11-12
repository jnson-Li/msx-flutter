import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_transfer/msx_transfer_amount_poller.dart';

void main() {
  group('划转页可转数量 3 秒轮询调度', () {
    test('默认每 3 秒触发一次刷新，启动时不会立即刷新', () {
      fakeAsync((async) {
        var count = 0;
        final poller = MSXTransferAmountPoller(
          refresh: () async => count++,
          shouldRefresh: () => true,
        )..start();

        async.elapse(const Duration(seconds: 2, milliseconds: 900));
        expect(count, 0);
        async.elapse(const Duration(milliseconds: 100));
        expect(count, 1);
        async.elapse(const Duration(seconds: 3));
        expect(count, 2);
        async.elapse(const Duration(seconds: 6));
        expect(count, 4);

        poller.stop();
      });
    });

    test('stop 之后不再触发，已离开页面不会继续请求', () {
      fakeAsync((async) {
        var count = 0;
        final poller = MSXTransferAmountPoller(
          refresh: () async => count++,
          shouldRefresh: () => true,
        )..start();

        async.elapse(const Duration(seconds: 3));
        expect(count, 1);
        poller.stop();
        expect(poller.isRunning, isFalse);
        async.elapse(const Duration(seconds: 30));
        expect(count, 1);
      });
    });

    test('重复 start 不会创建第二个定时器', () {
      fakeAsync((async) {
        var count = 0;
        final poller = MSXTransferAmountPoller(
          refresh: () async => count++,
          shouldRefresh: () => true,
        )
          ..start()
          ..start();

        async.elapse(const Duration(seconds: 3));
        expect(count, 1);
        poller.stop();
      });
    });

    test('上一次刷新未返回时跳过本次，避免请求叠加', () {
      fakeAsync((async) {
        var started = 0;
        final pending = Completer<void>();
        final poller = MSXTransferAmountPoller(
          refresh: () {
            started++;
            return pending.future;
          },
          shouldRefresh: () => true,
        )..start();

        async.elapse(const Duration(seconds: 3));
        expect(started, 1);
        // 第二、三个周期上一次仍未返回，不再发起新请求。
        async.elapse(const Duration(seconds: 6));
        expect(started, 1);

        pending.complete();
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 3));
        expect(started, 2);
        poller.stop();
      });
    });

    test('shouldRefresh 为 false 时跳过本次，条件恢复后继续刷新', () {
      fakeAsync((async) {
        var count = 0;
        var visible = false;
        final poller = MSXTransferAmountPoller(
          refresh: () async => count++,
          shouldRefresh: () => visible,
        )..start();

        // 页面被子页面、弹层盖住时不请求。
        async.elapse(const Duration(seconds: 9));
        expect(count, 0);
        expect(poller.isRunning, isTrue);

        // 返回页面后下一个周期恢复。
        visible = true;
        async.elapse(const Duration(seconds: 3));
        expect(count, 1);
        poller.stop();
      });
    });

    test('refresh 抛出异常不会中断后续轮询', () {
      fakeAsync((async) {
        var count = 0;
        final poller = MSXTransferAmountPoller(
          refresh: () async {
            count++;
            throw StateError('network down');
          },
          shouldRefresh: () => true,
        )..start();

        async.elapse(const Duration(seconds: 3));
        async.elapse(const Duration(seconds: 3));
        expect(count, 2);
        poller.stop();
      });
    });

    test('refreshImmediately 回到前台时立即补刷新一次', () {
      fakeAsync((async) {
        var count = 0;
        final poller = MSXTransferAmountPoller(
          refresh: () async => count++,
          shouldRefresh: () => true,
        )..start(refreshImmediately: true);

        async.flushMicrotasks();
        expect(count, 1);
        async.elapse(const Duration(seconds: 3));
        expect(count, 2);
        poller.stop();
      });
    });

    test('停止后可重新启动，用于后台回前台恢复', () {
      fakeAsync((async) {
        var count = 0;
        final poller = MSXTransferAmountPoller(
          refresh: () async => count++,
          shouldRefresh: () => true,
        )..start();

        async.elapse(const Duration(seconds: 3));
        poller.stop();
        async.elapse(const Duration(seconds: 9));
        expect(count, 1);

        poller.start();
        async.elapse(const Duration(seconds: 3));
        expect(count, 2);
        poller.stop();
      });
    });
  });
}
