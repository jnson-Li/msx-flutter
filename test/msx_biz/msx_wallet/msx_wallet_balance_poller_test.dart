import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_balance_poller.dart';

void main() {
  const interval = Duration(seconds: 8);

  test('start 幂等：重复启动只建一个 Timer，按间隔触发', () {
    fakeAsync((async) {
      var ticks = 0;
      final poller = MSXWalletBalancePoller(
        onTick: () async => ticks++,
        interval: interval,
      );
      poller.start();
      poller.start();
      poller.start();
      expect(poller.isActive, isTrue);

      async.elapse(interval);
      expect(ticks, 1);
      async.elapse(interval * 2);
      expect(ticks, 3);
      poller.dispose();
    });
  });

  test('stop 后不再触发，可重新 start', () {
    fakeAsync((async) {
      var ticks = 0;
      final poller = MSXWalletBalancePoller(
        onTick: () async => ticks++,
        interval: interval,
      );
      poller.start();
      async.elapse(interval);
      expect(ticks, 1);

      poller.stop();
      expect(poller.isActive, isFalse);
      async.elapse(interval * 3);
      expect(ticks, 1);

      poller.start();
      async.elapse(interval);
      expect(ticks, 2);
      poller.dispose();
    });
  });

  test('上一次 tick 未结束时跳过本次，结束后恢复', () {
    fakeAsync((async) {
      var started = 0;
      final pending = <Completer<void>>[];
      final poller = MSXWalletBalancePoller(
        onTick: () {
          started++;
          final completer = Completer<void>();
          pending.add(completer);
          return completer.future;
        },
        interval: interval,
      );
      poller.start();

      async.elapse(interval * 3);
      expect(started, 1, reason: '第一次未返回，后两次应被跳过');

      pending.single.complete();
      async.flushMicrotasks();
      async.elapse(interval);
      expect(started, 2);
      poller.dispose();
    });
  });

  test('tick 抛错不外抛，下一轮仍继续', () {
    fakeAsync((async) {
      var ticks = 0;
      final poller = MSXWalletBalancePoller(
        onTick: () async {
          ticks++;
          throw StateError('network');
        },
        interval: interval,
      );
      poller.start();
      async.elapse(interval);
      async.flushMicrotasks();
      async.elapse(interval);
      expect(ticks, 2);
      expect(poller.isActive, isTrue);
      poller.dispose();
    });
  });
}
