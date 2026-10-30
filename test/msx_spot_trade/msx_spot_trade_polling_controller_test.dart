import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_trade_polling_controller.dart';

void main() {
  test('可见登录页按原周期轮询，重复激活不会重复请求', () {
    fakeAsync((clock) {
      final fixture = _Fixture();
      fixture.polling
        ..start()
        ..start()
        ..scheduleOrders();
      clock.elapse(const Duration(seconds: 4));
      expect(fixture.orders, 0);
      expect(fixture.assets, 0);
      clock.elapse(const Duration(seconds: 1));
      expect(fixture.orders, 1);
      clock.elapse(const Duration(seconds: 5));
      expect(fixture.assets, 1);
      clock.elapse(const Duration(seconds: 10));
      expect(fixture.orders, 1);
      expect(fixture.assets, 2);
      fixture.polling.dispose();
      expect(clock.pendingTimers, isEmpty);
    });
  });

  test('未登录或不可见时不启动私有轮询', () {
    for (final loggedIn in [false, true]) {
      for (final visible in [false, true]) {
        if (loggedIn && visible) continue;
        fakeAsync((clock) {
          final fixture = _Fixture()
            ..loggedIn = loggedIn
            ..visible = visible;
          fixture.polling
            ..start()
            ..scheduleOrders();
          clock.elapse(const Duration(minutes: 1));
          expect(fixture.orders, 0);
          expect(fixture.assets, 0);
          expect(clock.pendingTimers, isEmpty);
          fixture.polling.dispose();
        });
      }
    }
  });

  // stop 除了取消已有 Timer，还让会话失活；模拟晚到请求仍尝试安排下一轮，
  // 即使可见性标记尚未更新，也不能在没有重新进入页面的情况下继续轮询。
  test('离页取消全部轮询，在途委托返回不能重新启动', () {
    fakeAsync((clock) {
      final fixture = _Fixture();
      fixture.polling
        ..start()
        ..scheduleOrders();
      clock.elapse(const Duration(seconds: 2));
      fixture.polling.stop();
      fixture.polling.scheduleOrders();
      clock.elapse(const Duration(minutes: 1));
      expect(fixture.orders, 0);
      expect(fixture.assets, 0);
      expect(fixture.polling.canPoll, isFalse);
      expect(clock.pendingTimers, isEmpty);
      fixture.polling.dispose();
    });
  });

  test('再进入页面恢复一份轮询，离页期间不产生请求', () {
    fakeAsync((clock) {
      final fixture = _Fixture();
      fixture.polling.start();
      fixture.visible = false;
      fixture.polling.stop();
      clock.elapse(const Duration(minutes: 1));
      expect(fixture.assets, 0);
      fixture.visible = true;
      fixture.polling
        ..start()
        ..start()
        ..scheduleOrders();
      clock.elapse(const Duration(seconds: 10));
      expect(fixture.orders, 1);
      expect(fixture.assets, 1);
      fixture.polling.dispose();
    });
  });

  test('未登录→登录→刷新→退出→重新登录不留下旧定时器', () {
    fakeAsync((clock) {
      final fixture = _Fixture()..loggedIn = false;
      fixture.polling.start();
      expect(clock.pendingTimers, isEmpty);
      fixture.loggedIn = true;
      fixture.polling
        ..start()
        ..scheduleOrders();
      clock.elapse(const Duration(seconds: 5));
      expect(fixture.orders, 1);
      fixture.polling.scheduleOrders();
      clock.elapse(const Duration(seconds: 5));
      expect(fixture.orders, 2);
      expect(fixture.assets, 1);
      fixture.loggedIn = false;
      fixture.polling.stop();
      fixture.polling.scheduleOrders();
      clock.elapse(const Duration(minutes: 1));
      expect(fixture.orders, 2);
      expect(fixture.assets, 1);
      fixture.loggedIn = true;
      fixture.polling
        ..start()
        ..scheduleOrders();
      clock.elapse(const Duration(seconds: 10));
      expect(fixture.orders, 3);
      expect(fixture.assets, 2);
      fixture.polling.dispose();
    });
  });

  for (final reason in ['invisible', 'logout', 'background']) {
    test('定时触发前重新检查 $reason，遗漏即时通知也不继续请求', () {
      fakeAsync((clock) {
        final fixture = _Fixture();
        fixture.polling
          ..start()
          ..scheduleOrders();
        if (reason == 'invisible') fixture.visible = false;
        if (reason == 'logout') fixture.loggedIn = false;
        if (reason == 'background') fixture.foreground = false;
        clock.elapse(const Duration(minutes: 1));
        expect(fixture.orders, 0);
        expect(fixture.assets, 0);
        expect(clock.pendingTimers, isEmpty);
        fixture.polling.dispose();
      });
    });
  }

  test('销毁后不能重新激活或安排轮询', () {
    fakeAsync((clock) {
      final fixture = _Fixture();
      fixture.polling
        ..start()
        ..scheduleOrders()
        ..dispose();
      fixture.polling
        ..start()
        ..scheduleOrders();
      clock.elapse(const Duration(minutes: 1));
      expect(fixture.orders, 0);
      expect(fixture.assets, 0);
      expect(clock.pendingTimers, isEmpty);
    });
  });
}

class _Fixture {
  bool visible = true;
  bool loggedIn = true;
  bool foreground = true;
  int orders = 0;
  int assets = 0;
  late final polling = MSXSpotTradePollingController(
    shouldPoll: () => visible && loggedIn && foreground,
    refreshOrders: () => orders++,
    refreshAssets: () => assets++,
  );
}
