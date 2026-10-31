import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_rwa_trade_session_controller.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

final _base = DateTime.utc(2026, 10, 31, 10);

MSXRwaSpotSession _snapshot(String state,
        {int id = 1,
        DateTime? now,
        List<MSXRwaSpotSessionWindow> windows = const []}) =>
    MSXRwaSpotSession(
      symbolId: id,
      state: state,
      serverTime: now ?? _base,
      receivedAtMillis: (now ?? _base).millisecondsSinceEpoch,
      sessions: windows,
    );

MSXRwaSpotSessionWindow _window(MSXMarketSession state, int start, int end) =>
    MSXRwaSpotSessionWindow(
      session: state,
      startAt: _base.add(Duration(seconds: start)),
      endAt: _base.add(Duration(seconds: end)),
      tradable: state != MSXMarketSession.closed,
    );

void main() {
  // 标签接入不得改写交易限制，也不因 canPlaceOrder 的默认值新增下单门槛。
  for (final state in [
    'PRE_MARKET',
    'REGULAR',
    'POST_MARKET',
    'CLOSED',
    'HALTED'
  ]) {
    testWidgets('$state 保留市价及非市价下单规则', (tester) async {
      final controller = MSXRwaTradeSessionController(
        fetch: (_) async => _snapshot(state),
        localNowMillis: () => _base.millisecondsSinceEpoch,
      );
      addTearDown(controller.dispose);
      controller.activate(1);
      expect(controller.loading, isTrue);
      await tester.pump();
      expect(controller.loading, isFalse);
      expect(controller.showClosed, state == 'CLOSED');
      expect(controller.allowsOrder(isMarket: true),
          state != 'CLOSED' && state != 'HALTED');
      expect(controller.allowsOrder(isMarket: false), state != 'HALTED');
      controller.stop();
    });
  }

  test('普通状态每个时段边界都重拉，停牌仍只选收盘和下次开盘边界', () {
    final windows = [
      _window(MSXMarketSession.preMarket, 0, 2),
      _window(MSXMarketSession.regular, 2, 4),
      _window(MSXMarketSession.afterHours, 4, 6),
      _window(MSXMarketSession.closed, 6, 8),
    ];
    for (var i = 0; i < windows.length; i++) {
      expect(
          rwaTradeSessionBoundary(_snapshot('REGULAR', windows: windows),
              _base.add(Duration(seconds: i * 2))),
          windows[i].endAt);
    }
    expect(
        rwaTradeSessionBoundary(_snapshot('HALTED', windows: windows), _base),
        windows[2].endAt);
    expect(
        rwaTradeSessionBoundary(_snapshot('CLOSED', windows: windows),
            _base.add(const Duration(seconds: 8))),
        isNull);
  });

  testWidgets('边界请求未返回前保留休市限制，收到新 state 后才放开市价', (tester) async {
    var localNow = _base;
    final opened = Completer<MSXRwaSpotSession?>();
    var calls = 0;
    final controller = MSXRwaTradeSessionController(
      localNowMillis: () => localNow.millisecondsSinceEpoch,
      fetch: (_) {
        calls++;
        return calls == 1
            ? Future.value(_snapshot('CLOSED', windows: [
                _window(MSXMarketSession.closed, 0, 2),
                _window(MSXMarketSession.preMarket, 2, 8),
              ]))
            : opened.future;
      },
    );
    addTearDown(controller.dispose);
    controller.activate(1);
    await tester.pump();
    expect(controller.allowsOrder(isMarket: true), isFalse);
    localNow = _base.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 2);
    expect(controller.value?.state, 'CLOSED');
    expect(controller.allowsOrder(isMarket: true), isFalse);
    expect(controller.loading, isFalse);
    opened.complete(_snapshot('PRE_MARKET', now: localNow));
    await tester.pump();
    expect(controller.value?.state, 'PRE_MARKET');
    expect(controller.allowsOrder(isMarket: true), isTrue);
    controller.stop();
  });

  testWidgets('盘前到盘中、盘后到休市时刷新同一币对并更新限制', (tester) async {
    var now = _base;
    var calls = 0;
    final states = ['PRE_MARKET', 'REGULAR', 'POST_MARKET', 'CLOSED'];
    final windows = [
      _window(MSXMarketSession.preMarket, 0, 2),
      _window(MSXMarketSession.regular, 2, 4),
      _window(MSXMarketSession.afterHours, 4, 6),
      _window(MSXMarketSession.closed, 6, 8),
    ];
    final controller = MSXRwaTradeSessionController(
      fetch: (_) async =>
          _snapshot(states[calls++], now: now, windows: windows),
      localNowMillis: () => now.millisecondsSinceEpoch,
    );
    addTearDown(controller.dispose);
    controller.activate(1);
    await tester.pump();
    for (var i = 0; i < states.length; i++) {
      expect(calls, i + 1);
      expect(controller.value?.state, states[i]);
      expect(controller.allowsOrder(isMarket: true), i != 3);
      expect(controller.allowsOrder(isMarket: false), isTrue);
      if (i < states.length - 1) {
        now = now.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
      }
    }
    controller.stop();
  });

  testWidgets('刷新异常保留旧休市快照，15秒后重试成功再恢复市价', (tester) async {
    var now = _base;
    var calls = 0;
    final controller = MSXRwaTradeSessionController(
      localNowMillis: () => now.millisecondsSinceEpoch,
      fetch: (_) async {
        calls++;
        if (calls == 1) {
          return _snapshot('CLOSED', windows: [
            _window(MSXMarketSession.closed, 0, 2),
          ]);
        }
        if (calls == 2) throw StateError('offline test');
        return _snapshot('REGULAR', now: now);
      },
    );
    addTearDown(controller.dispose);
    controller.activate(1);
    await tester.pump();
    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 2);
    expect(controller.loading, isFalse);
    expect(controller.showClosed, isTrue);
    expect(controller.allowsOrder(isMarket: true), isFalse);
    now = now.add(const Duration(seconds: 15));
    await tester.pump(const Duration(seconds: 15));
    expect(calls, 3);
    expect(controller.allowsOrder(isMarket: true), isTrue);
    controller.stop();
  });

  testWidgets('切币对及停止后丢弃旧响应，并取消后续刷新', (tester) async {
    final first = Completer<MSXRwaSpotSession?>();
    final second = Completer<MSXRwaSpotSession?>();
    var calls = 0;
    final controller = MSXRwaTradeSessionController(
      fetch: (id) {
        calls++;
        return id == 1 ? first.future : second.future;
      },
      localNowMillis: () => _base.millisecondsSinceEpoch,
    );
    addTearDown(controller.dispose);
    controller.activate(1);
    controller.activate(2);
    first.complete(_snapshot('HALTED'));
    await tester.pump();
    expect(controller.value, isNull);
    expect(controller.loading, isTrue);
    second.complete(_snapshot('REGULAR', id: 2));
    await tester.pump();
    expect(controller.value?.symbolId, 2);
    expect(controller.loading, isFalse);
    controller.stop();
    await tester.pump(const Duration(minutes: 2));
    expect(calls, 2);
    controller.activate(1);
    controller.stop();
    await tester.pump();
    expect(controller.value, isNull);
    expect(controller.loading, isFalse);
  });

  testWidgets('首次接口失败或币对无效时结束占位，不伪造交易状态', (tester) async {
    final controller = MSXRwaTradeSessionController(
      fetch: (_) async => null,
      localNowMillis: () => _base.millisecondsSinceEpoch,
    );
    addTearDown(controller.dispose);
    controller.activate(1);
    await tester.pump();
    expect(controller.loading, isFalse);
    expect(controller.value, isNull);
    controller.activate(null);
    expect(controller.loading, isFalse);
    expect(controller.value, isNull);
  });
}
