import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_silent_retry.dart';

void main() {
  const delays = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 3),
  ];

  test('失败后按退避间隔静默重试，期间返回 true 保持骨架屏', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var calls = 0;

      expect(retry.onFailure('rank', () => calls++), isTrue);
      async.elapse(const Duration(milliseconds: 999));
      expect(calls, 0);
      async.elapse(const Duration(milliseconds: 1));
      expect(calls, 1);

      // 第二次失败等待 2 秒。
      expect(retry.onFailure('rank', () => calls++), isTrue);
      async.elapse(const Duration(seconds: 1));
      expect(calls, 1);
      async.elapse(const Duration(seconds: 1));
      expect(calls, 2);
    });
  });

  test('静默重试次数用完后返回 false，交给界面展示失败态', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var calls = 0;

      for (var i = 0; i < delays.length; i++) {
        expect(retry.onFailure('rank', () => calls++), isTrue);
        async.elapse(delays[i]);
      }
      expect(calls, delays.length);

      expect(retry.onFailure('rank', () => calls++), isFalse);
      async.elapse(const Duration(minutes: 1));
      expect(calls, delays.length);
    });
  });

  test('成功后清零计数并取消待执行的重试', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var calls = 0;
      retry.onFailure('rank', () => calls++);

      retry.onSuccess('rank');
      async.elapse(const Duration(minutes: 1));
      expect(calls, 0);

      // 计数已清零，又能完整静默重试。
      for (var i = 0; i < delays.length; i++) {
        expect(retry.onFailure('rank', () {}), isTrue);
        async.elapse(delays[i]);
      }
      expect(retry.onFailure('rank', () {}), isFalse);
    });
  });

  test('不同榜单的计数互不影响', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      for (var i = 0; i < delays.length; i++) {
        retry.onFailure('spot', () {});
        async.elapse(delays[i]);
      }

      expect(retry.onFailure('spot', () {}), isFalse);
      expect(retry.onFailure('futures', () {}), isTrue);
    });
  });

  test('网络恢复时立刻执行等待中的重试，并重新享有完整次数', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var spot = 0;
      var futures = 0;
      for (var i = 0; i < delays.length - 1; i++) {
        retry.onFailure('spot', () => spot++);
        async.elapse(delays[i]);
      }
      spot = 0;
      retry.onFailure('spot', () => spot++);
      retry.onFailure('futures', () => futures++);

      retry.retryPendingNow();

      expect(spot, 1);
      expect(futures, 1);
      // 原定的定时器已取消，不会再重复执行。
      async.elapse(const Duration(minutes: 1));
      expect(spot, 1);
      expect(futures, 1);
      // 计数清零。
      for (var i = 0; i < delays.length; i++) {
        expect(retry.onFailure('spot', () {}), isTrue);
        async.elapse(delays[i]);
      }
    });
  });

  test('reset 取消待执行重试并清零计数', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var calls = 0;
      retry.onFailure('rank', () => calls++);

      retry.reset();
      async.elapse(const Duration(minutes: 1));

      expect(calls, 0);
      expect(retry.onFailure('rank', () {}), isTrue);
    });
  });

  test('销毁后不再重试，失败登记返回 true 避免展示失败态', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var calls = 0;
      retry.onFailure('rank', () => calls++);

      retry.dispose();
      async.elapse(const Duration(minutes: 1));

      expect(calls, 0);
      expect(retry.onFailure('rank', () => calls++), isTrue);
      async.elapse(const Duration(minutes: 1));
      expect(calls, 0);
    });
  });

  test('重试回调再次失败时可以继续登记下一次', () {
    fakeAsync((async) {
      final retry = MSXHomeSilentRetry(delays: delays);
      var calls = 0;
      void attempt() {
        calls++;
        retry.onFailure('rank', attempt);
      }

      retry.onFailure('rank', attempt);
      async.elapse(const Duration(minutes: 1));

      // 3 次静默重试全部失败后停止，不会无限重试。
      expect(calls, delays.length);
    });
  });
}
