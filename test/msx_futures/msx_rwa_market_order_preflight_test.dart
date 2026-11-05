import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_market_order_preflight.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_rwa/msx_rwa_futures_close_policy.dart';

void main() {
  const rwa = MSXKlineMarketType.rwaFutures;
  const marketOrder = MSXFuturesOrderType.MARKET;

  // 用本地 session 替身验证提交决策，不连接行情或真实下单接口。
  for (final sessionState in [
    'REGULAR',
    'PRE_MARKET',
    'POST_MARKET',
    'CLOSED',
    'HALTED',
  ]) {
    test('market submission uses fresh server state: $sessionState', () async {
      var requests = 0;
      var tips = 0;
      var submissions = 0;
      final policy = MSXRwaFuturesClosePolicy(loader: (id) async {
        requests++;
        return MSXRwaSpotSession(
          symbolId: id,
          state: sessionState,
          canPlaceOrder: sessionState != 'CLOSED' && sessionState != 'HALTED',
          serverTime: DateTime.utc(2026, 10, 21),
          receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
          sessions: const [],
        );
      });
      final allowed = await canSubmitFuturesMarketOrder(
        market: rwa,
        orderType: marketOrder,
        loadLimitOnly: () => policy.requiresLimitPrice(rwa, [
          MSXFuturesSymbolModel.fromMap({'id': 104, 'symbol': 'spcx_usdt'}),
        ]),
        isCurrent: () => true,
        onClosed: () => tips++,
      );
      if (allowed) submissions++;
      final closed = sessionState == 'CLOSED' || sessionState == 'HALTED';
      expect(requests, 1);
      expect(submissions, closed ? 0 : 1);
      expect(tips, closed ? 1 : 0);
    });
  }

  // 即使仍在盘前/盘中/盘后，接口拒绝也须拦截；下一次明确允许才放开市价。
  for (final state in ['PRE_MARKET', 'REGULAR', 'POST_MARKET']) {
    test(
      '$state respects denied and restored canPlaceOrder permission',
      () async {
        var tips = 0;
        var permission = false;
        final policy = MSXRwaFuturesClosePolicy(
          loader: (id) async => MSXRwaSpotSession.parse({
            'symbolId': id,
            'state': state,
            'canPlaceOrder': permission,
          }, receivedAtMillis: DateTime.now().millisecondsSinceEpoch),
        );
        Future<bool> submit() => canSubmitFuturesMarketOrder(
          market: rwa,
          orderType: marketOrder,
          loadLimitOnly: () => policy.requiresLimitPrice(rwa, [
            MSXFuturesSymbolModel.fromMap({'id': 104, 'symbol': 'aapl_usdt'}),
          ]),
          isCurrent: () => true,
          onClosed: () => tips++,
        );
        expect(await submit(), isFalse);
        expect(tips, 1);
        permission = true;
        expect(await submit(), isTrue);
        expect(tips, 1);
      },
    );
  }

  test('normal futures and non-market RWA orders bypass session lookup',
      () async {
    for (final market in [MSXKlineMarketType.uType, rwa]) {
      for (final type in MSXFuturesOrderType.values) {
        if (market == rwa && type == marketOrder) continue;
        expect(
            await canSubmitFuturesMarketOrder(
              market: market,
              orderType: type,
              loadLimitOnly: () => throw StateError('must not query'),
              isCurrent: () => true,
              onClosed: () => fail('must not show closed tip'),
            ),
            isTrue);
      }
    }
  });

  test('failed or duplicate session lookup never permits submission', () async {
    expect(
        await canSubmitFuturesMarketOrder(
          market: rwa,
          orderType: marketOrder,
          loadLimitOnly: () async => null,
          isCurrent: () => true,
          onClosed: () => fail('lookup failure is not a closed-market result'),
        ),
        isFalse);
  });

  test('waits for session and rejects stale or disposed submission', () async {
    final response = Completer<bool?>();
    var current = true;
    var completed = false;
    final result = canSubmitFuturesMarketOrder(
      market: rwa,
      orderType: marketOrder,
      loadLimitOnly: () => response.future,
      isCurrent: () => current,
      onClosed: () => fail('stale context must not show a tip'),
    ).then((allowed) {
      completed = true;
      return allowed;
    });
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);
    current = false;
    response.complete(false);
    expect(await result, isFalse);
  });

  test('confirmation-time open result is not cached for submission', () async {
    var closed = false;
    var requests = 0;
    Future<bool> check() => canSubmitFuturesMarketOrder(
          market: rwa,
          orderType: marketOrder,
          loadLimitOnly: () async {
            requests++;
            return closed;
          },
          isCurrent: () => true,
          onClosed: () {},
        );
    expect(await check(), isTrue);
    closed = true;
    expect(await check(), isFalse);
    expect(requests, 2);
  });

  test('trade page gates common confirmed and unconfirmed submission entry',
      () {
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final entry = source.substring(source.indexOf('void _fetchAddOrder('),
        source.indexOf('void _submitAddOrder('));
    expect(entry, contains('canSubmitFuturesMarketAction('));
    expect(entry, contains('symbol: symbol,'));
    expect(
        entry,
        contains(
            'if (allowed && mounted && _isLogin) _submitAddOrder(isBuy);'));
    expect(entry, contains('_isCheckingMarketOrderSession'));
    expect(
        entry,
        contains(
            'if (!mounted || !_isLogin || widget.coinType != market) return false;'));
    expect(entry, contains('current.symbolM.id == symbolId'));
    expect(entry, contains('current.countInputValue == count'));
  });
}
