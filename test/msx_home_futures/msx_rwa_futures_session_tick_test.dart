import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

void main() {
  const closedStart = Duration(hours: 1);
  final closedEnd = DateTime.utc(2026, 11, 3, 9);

  MSXRwaSpotSession session({
    required String state,
    required DateTime serverTime,
    required List<MSXRwaSpotSessionWindow> windows,
    bool canPlaceOrder = true,
  }) {
    return MSXRwaSpotSession(
      symbolId: 103,
      state: state,
      canPlaceOrder: canPlaceOrder,
      serverTime: serverTime,
      receivedAtMillis: serverTime.millisecondsSinceEpoch,
      sessions: windows,
    );
  }

  MSXRwaSpotSessionWindow window(
    MSXMarketSession type,
    DateTime start,
    DateTime end,
  ) {
    return MSXRwaSpotSessionWindow(
      session: type,
      startAt: start,
      endAt: end,
      tradable: type != MSXMarketSession.closed,
    );
  }

  test('服务器时间到达休市结束点就要刷新，不等手机墙钟', () {
    final start = closedEnd.subtract(closedStart);
    final data = session(
      state: 'CLOSED',
      serverTime: start.add(const Duration(minutes: 30)),
      windows: [window(MSXMarketSession.closed, start, closedEnd)],
    );
    final before = rwaFuturesSessionTick(
      data: data,
      now: closedEnd.subtract(const Duration(seconds: 1)),
      nextFetchAt: closedEnd,
    );
    expect(before.session, MSXMarketSession.closed);
    expect(before.closed, isTrue);
    expect(before.fetchDue, isFalse);

    // 倒计时按服务器校正时间归零。此时即使手机时钟仍慢两分钟，也必须拉取。
    final atEnd = rwaFuturesSessionTick(
      data: data,
      now: closedEnd,
      nextFetchAt: closedEnd,
    );
    expect(atEnd.session, MSXMarketSession.closed);
    expect(atEnd.closed, isTrue);
    expect(atEnd.fetchDue, isTrue);
    expect(nextRwaSpotSessionFetchAt(data, data.serverTime), closedEnd);
  });

  test('时间表里已有下一段时，归零后立刻进入该时段并放开市价', () {
    final start = closedEnd.subtract(closedStart);
    final preEnd = closedEnd.add(const Duration(hours: 5, minutes: 30));
    final data = session(
      state: 'CLOSED',
      serverTime: start.add(const Duration(minutes: 30)),
      windows: [
        window(MSXMarketSession.closed, start, closedEnd),
        window(MSXMarketSession.preMarket, closedEnd, preEnd),
      ],
    );
    final tick = rwaFuturesSessionTick(
      data: data,
      now: closedEnd,
      nextFetchAt: closedEnd,
    );
    expect(tick.session, MSXMarketSession.preMarket);
    expect(tick.closed, isFalse);
    expect(tick.fetchDue, isTrue);
  });

  // 时段可进入盘中，但服务端的拒绝必须持续到后续允许响应。
  test(
    'server denial stays blocked across local transition to an open session',
    () {
      final data = session(
        state: 'CLOSED',
        canPlaceOrder: false,
        serverTime: closedEnd.subtract(const Duration(minutes: 30)),
        windows: [
          window(
            MSXMarketSession.closed,
            closedEnd.subtract(closedStart),
            closedEnd,
          ),
          window(
            MSXMarketSession.regular,
            closedEnd,
            closedEnd.add(const Duration(hours: 5)),
          ),
        ],
      );
      final tick = rwaFuturesSessionTick(
        data: data,
        now: closedEnd,
        nextFetchAt: closedEnd,
      );
      expect(tick.session, MSXMarketSession.regular);
      expect(tick.closed, isTrue);
      expect(tick.fetchDue, isTrue);
      final allowed = session(
        state: 'REGULAR',
        canPlaceOrder: true,
        serverTime: closedEnd,
        windows: const [],
      );
      expect(isRwaFuturesMarketOrderBlocked(allowed, closedEnd), isFalse);
    },
  );

  test('停牌保持非交易时段，未到重试点不刷新', () {
    final data = session(
      state: 'HALTED',
      serverTime: closedEnd,
      windows: const [],
    );
    final later = closedEnd.add(rwaSpotSessionHaltedRefresh);
    final tick = rwaFuturesSessionTick(
      data: data,
      now: closedEnd,
      nextFetchAt: later,
    );
    expect(tick.session, MSXMarketSession.nonTrading);
    expect(tick.closed, isTrue);
    expect(tick.fetchDue, isFalse);
    expect(
      rwaSessionRefreshDue(serverNow: later, nextFetchAt: later),
      isTrue,
    );
    expect(rwaSessionRefreshDue(serverNow: later, nextFetchAt: null), isFalse);
  });

  test('飞行中的请求保留更早的未来边界，到点后才延后重试', () {
    final now = closedEnd.subtract(const Duration(seconds: 20));
    expect(
      rwaSessionDeadlineWhileLoading(serverNow: now, nextFetchAt: closedEnd),
      closedEnd,
    );
    expect(
      rwaSessionDeadlineWhileLoading(
          serverNow: closedEnd, nextFetchAt: closedEnd),
      closedEnd.add(rwaSpotSessionRetryDelay),
    );
    expect(
      rwaSessionDeadlineWhileLoading(serverNow: now, nextFetchAt: null),
      now.add(rwaSpotSessionRetryDelay),
    );
  });

  test('交易页到点刷新走服务器时钟，不再用手机墙钟排程', () {
    final source = File(
      'lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart',
    ).readAsStringSync();
    expect(source, contains('rwaFuturesSessionTick('));
    expect(source, contains('rwaSessionDeadlineWhileLoading('));
    expect(source, contains('_rwaSessionClock()'));
    expect(source, isNot(contains('difference(DateTime.now())')));
  });
}
