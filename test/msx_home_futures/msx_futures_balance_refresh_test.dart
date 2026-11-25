import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart'
    show parseFuturesTradingBalanceDetail, parseFuturesTradingBalanceList;
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

MSXFuturesSymbolModel _symbol(String name, [Map<String, dynamic>? overrides]) =>
    MSXFuturesSymbolModel.fromMap({
      'symbol': name,
      'baseCoin': name.split('_').first,
      'quoteCoin': 'usdt',
      'contractSize': '0.001',
      'minQty': '1',
      'underlyingType': 'U_BASED',
      'initPositionType': 'CROSSED',
      'initLeverage': 10,
      ...?overrides,
    });

MSXFuturesBalanceModel _balance(String amount) =>
    MSXFuturesBalanceModel.fromMap({
      'coin': 'usdt',
      'availableBalanceBase': amount,
      'availableBalance': amount,
      'walletBalance': '100',
      'isolatedMargin': '0',
      'crossedMargin': '0',
      'openOrderMarginFrozen': '0',
    });

void main() {
  test('交易余额解析区分成功空数据、真实零和错误结构', () {
    expect(parseFuturesTradingBalanceList(null), isEmpty);
    expect(parseFuturesTradingBalanceList([]), isEmpty);
    expect(parseFuturesTradingBalanceDetail(null).coin, isEmpty);
    expect(parseFuturesTradingBalanceDetail(<String, dynamic>{}).coin, isEmpty);
    final zero = _balance('0').toMap();
    expect(parseFuturesTradingBalanceList([zero]).single.availableBalanceBase,
        '0');
    expect(parseFuturesTradingBalanceDetail(zero).availableBalanceBase, '0');
    expect(() => parseFuturesTradingBalanceList({}), throwsFormatException);
    expect(() => parseFuturesTradingBalanceList([null]), throwsFormatException);
    expect(() => parseFuturesTradingBalanceList([<String, dynamic>{}]),
        throwsFormatException);
    expect(() => parseFuturesTradingBalanceDetail([]), throwsFormatException);
  });

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets('${market.name} 可开数量与保证金校验保留循环小数边界', (tester) async {
      final h = await _Harness.mount(tester, market);
      final notifier = h.container.read(h.provider.notifier);
      h.state.select('btc_usdt', {
        'contractSize': '1',
        'initLeverage': 3,
      });
      notifier.updateOrderType(MSXFuturesOrderType.LIMIT);
      notifier.updateUnitType(MSXUnitType.cont);
      notifier.updatePriceInputValue('1');
      notifier.updateCountInputValue('1');

      for (final entry in {
        '0.3333333333333333333333333333333333': false,
        '0.3333333333333333333333333333333334': true,
      }.entries) {
        final request = h.state.refresh();
        h.details.last.complete(_balance(entry.key));
        await request;
        final state = h.container.read(h.provider);
        for (final direction in [
          MSXLongShortDirection.LONG,
          MSXLongShortDirection.SHORT,
        ]) {
          expect(state.getMaxOpenOrCloseZhang(direction),
              entry.value ? Decimal.one : Decimal.zero);
          expect(state.hasOpeningMargin(direction), entry.value);
        }
      }
      await h.dispose();
    });

    testWidgets('${market.name} 面值和费率保留接口精度，整数边界不进位', (tester) async {
      final h = await _Harness.mount(tester, market);
      final notifier = h.container.read(h.provider.notifier);
      const direction = MSXLongShortDirection.LONG;
      Future<void> check({
        required String face,
        required String fee,
        required int maximum,
        required bool coversMargin,
      }) async {
        final symbol = _symbol('btc_usdt', {
          'contractSize': face,
          'takerFee': fee,
          'initLeverage': 3,
        });
        h.state.select('btc_usdt', symbol.toMap());
        notifier.updateOrderType(MSXFuturesOrderType.LIMIT);
        notifier.updateUnitType(MSXUnitType.cont);
        notifier.updatePriceInputValue('3');
        notifier.updateCountInputValue('1');
        final request = h.state.refresh();
        h.details.last.complete(_balance('1'));
        await request;
        final state = h.container.read(h.provider);
        expect(
            state.getMaxOpenOrCloseZhang(direction), Decimal.fromInt(maximum));
        expect(state.hasOpeningMargin(direction), coversMargin);
      }

      await check(face: '1', fee: '0', maximum: 1, coversMargin: true);
      await check(
          face: '1.0000000000000000001',
          fee: '0',
          maximum: 0,
          coversMargin: false);
      await check(
          face: '1',
          fee: '0.0000000000000000001',
          maximum: 0,
          coversMargin: true);

      await check(face: '1', fee: '0', maximum: 1, coversMargin: true);
      notifier.updateUnitType(MSXUnitType.costValue);
      notifier.updateCountInputValue('1');
      final costState = h.container.read(h.provider);
      expect(costState.getZhang(direction), Decimal.one);
      expect(costState.getMath(direction).openLongMargins(), Decimal.one);
      expect(costState.hasOpeningMargin(direction), isTrue);
      await h.dispose();
    });

    testWidgets('${market.name} 风险档位和挂单保证金按精确值限制可开数量', (tester) async {
      final h = await _Harness.mount(tester, market);
      final notifier = h.container.read(h.provider.notifier);
      h.state.select('btc_usdt', {
        'contractSize': '1',
        'initLeverage': 3,
        'takerFee': '0',
      });
      notifier.updateOrderType(MSXFuturesOrderType.LIMIT);
      notifier.updatePriceInputValue('1');
      notifier.updateAllPositionList([
        MSXFuturesPositionModel.fromMap({
          'symbol': 'btc_usdt',
          'positionSide': 'LONG',
          'positionType': 'CROSSED',
          'positionSize': '0',
          'openOrderMarginFrozen': '1',
          'leverage': 3,
        }),
      ]);
      for (final threshold in {
        '3.9999999999999999999999999999999999': Decimal.zero,
        '4': Decimal.one,
      }.entries) {
        notifier.updateAllLeverList([
          MSXFuturesLeverageResult(
            symbol: 'btc_usdt',
            leverageBrackets: [
              MSXFuturesLeverageModel(
                maxLeverage: '3',
                maxNominalValue: threshold.key,
                maintMarginRate: '0.01',
              ),
            ],
          ),
        ]);
        final state = h.container.read(h.provider);
        expect(state.getMaxOpenOrCloseZhang(MSXLongShortDirection.LONG),
            threshold.value);
      }
      await h.dispose();
    });
    testWidgets('${market.name} 下单成功刷新入口无余额 WS 时扣减，稍后有限补查', (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.submitted();
      await tester.pump(const Duration(milliseconds: 199));
      expect(h.details, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(h.details, hasLength(1));
      h.respond(0, '90');
      await tester.pump();
      expect(h.available, '90.00');
      await tester.pump();
      expect(find.text('90.00'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 3300));
      expect(h.details, hasLength(2));
      h.respond(1, '89.99');
      await tester.pump();
      expect(h.available, '89.99');
      await tester.pump(const Duration(seconds: 10));
      expect(h.details, hasLength(2));
      await h.dispose();
    });

    testWidgets('${market.name} 私有成交事件密集推送合并，NEW 不触发，部分/全部成交均刷新',
        (tester) async {
      final h = await _Harness.mount(tester, market);
      h.order('NEW');
      await tester.pump(const Duration(milliseconds: 200));
      expect(h.details, isEmpty);
      for (var i = 0; i < 20; i++) {
        h.state.didReceiveFuturesUserTradeData(
            MSXFuturesTradeOrder(orderId: 'fixture-order', quantity: '1000'));
      }
      h.order('PARTIALLY_FILLED');
      await tester.pump(const Duration(milliseconds: 200));
      expect(h.details, hasLength(1));
      expect(h.lists, hasLength(market == MSXKlineMarketType.uType ? 1 : 0));
      h.respond(0, '95');
      await tester.pump();
      expect(h.available, '95.00');
      h.order('FILLED');
      await tester.pump(const Duration(milliseconds: 200));
      expect(h.details, hasLength(2));
      h.respond(1, '90');
      await tester.pump();
      expect(h.available, '90.00');
      await h.dispose();
      await tester.pump(const Duration(seconds: 5));
      expect(h.details, hasLength(2));
    });

    testWidgets('${market.name} 在途请求合并补查，旧详情和列表不能覆盖较新 WS', (tester) async {
      final h = await _Harness.mount(tester, market);
      final first = h.state.refresh();
      // 原详情请求在成交前发出；成交后的刷新必须再查一次，不复用旧快照作最终结果。
      h.state.didReceiveFuturesUserTradeData(MSXFuturesTradeOrder());
      await tester.pump(const Duration(milliseconds: 200));
      for (var i = 0; i < 5; i++) {
        unawaited(h.state.refresh(includeList: true));
      }
      expect(h.details, hasLength(1));
      h.ws('90');
      h.details[0].complete(_balance('100'));
      await first;
      await tester.pump();
      expect(h.available, '90.00');
      expect(h.details, hasLength(2));
      expect(h.lists, hasLength(market == MSXKlineMarketType.uType ? 1 : 0));
      h.ws('80');
      h.details[1].complete(_balance('95'));
      if (h.lists.isNotEmpty) h.lists[0].complete([_balance('99')]);
      await tester.pump();
      expect(h.available, '80.00');
      expect(h.container.read(h.provider).balanceM.availableBalanceBase, '80');
      final latest = h.state.refresh(includeList: true);
      h.respond(2, '79.123456789', listIndex: 1);
      await latest;
      await tester.pump();
      expect(h.available, '79.12');
      expect(h.container.read(h.provider).balanceM.availableBalanceBase,
          '79.123456789');
      await h.dispose();
    });

    testWidgets('${market.name} 切币切回、切账号、退出和销毁拒绝旧响应且不阻塞新请求', (tester) async {
      final h = await _Harness.mount(tester, market);
      final old = h.state.refresh();
      h.state.select('eth_usdt');
      final other = h.state.refresh();
      h.state.select('btc_usdt');
      final back = h.state.refresh();
      h.state.session = 'fixture-session-b';
      final account = h.state.refresh();
      expect(h.details, hasLength(4));
      h.details[3].complete(_balance('60'));
      await account;
      h.details[0].complete(_balance('100'));
      h.details[1].complete(_balance('99'));
      h.details[2].complete(_balance('98'));
      await Future.wait([old, other, back]);
      await tester.pump();
      expect(h.available, '60.00');
      final logout = h.state.refresh();
      h.state.loggedIn = false;
      h.details[4].complete(_balance('80'));
      await logout;
      h.ws('90');
      await tester.pump();
      expect(h.available, '60.00');
      await h.state.refresh();
      expect(h.details, hasLength(5));
      h.state.loggedIn = true;
      final disposed = h.state.refresh();
      h.state.submitted();
      await h.dispose();
      h.details[5].complete(_balance('70'));
      await disposed;
      await tester.pump(const Duration(seconds: 5));
      expect(h.container.read(h.provider).balanceM.availableBalanceBase, '60');
      expect(h.details, hasLength(6));
      expect(tester.takeException(), isNull);
    });

    testWidgets('${market.name} 诊断关联 WS、HTTP 丢弃原因与结算窗口，不泄露余额', (tester) async {
      final lines = <String>[];
      final oldPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
      try {
        final h = await _Harness.mount(tester, market);
        h.state.submitted();
        await tester.pump(const Duration(milliseconds: 200));
        h.ws('90.123456789012345678');
        h.respond(0, '99.987654321098765432');
        await tester.pump();
        expect(h.available, '90.12');
        await tester.pump(const Duration(milliseconds: 3300));
        h.respond(1, '90.123456789012345678');
        await tester.pump();
        if (MSXFuturesRefreshDiagnostics.enabled) {
          expect(
              lines.any((line) =>
                  line.contains('balance.websocket.page.applied') &&
                  line.contains('wsTrace=balance-ws-fixture') &&
                  line.contains('availableBalanceBaseChanged=true')),
              isTrue);
          expect(
              lines.any((line) =>
                  line.contains('balance.http.detail.ignored') &&
                  line.contains('reason=newer-balance-event')),
              isTrue);
          expect(
              lines.any((line) =>
                  line.contains('balance.settlement.confirmation') &&
                  line.contains('balanceWsReceived=true') &&
                  line.contains('balanceWsCount=1')),
              isTrue);
          expect(lines.join(), isNot(contains('90.123456789012345678')));
          expect(lines.join(), isNot(contains('99.987654321098765432')));
        }
        lines.clear();
        h.state.submitted();
        await tester.pump(const Duration(milliseconds: 200));
        h.respond(2, '80');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 3300));
        h.respond(3, '80');
        await tester.pump();
        if (MSXFuturesRefreshDiagnostics.enabled) {
          expect(
              lines.any((line) =>
                  line.contains('balance.settlement.confirmation') &&
                  line.contains('balanceWsReceived=false') &&
                  line.contains('balanceWsCount=0')),
              isTrue);
        }
        expect(h.available, '80.00');
        await h.dispose();
      } finally {
        debugPrint = oldPrint;
      }
    });

    testWidgets('${market.name} WS 已更新后仍补查最终余额，后续手动刷新保持可用', (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.submitted();
      h.state.didReceiveFuturesUserTradeData(MSXFuturesTradeOrder());
      h.order('FILLED');
      h.ws('90');
      await tester.pump();
      expect(h.available, '90.00');
      expect(h.details, isEmpty);
      await tester.pump(const Duration(milliseconds: 200));
      expect(h.details, hasLength(1));
      h.respond(0, '89');
      await tester.pump();
      expect(h.available, '89.00');
      await tester.pump(const Duration(milliseconds: 3300));
      expect(h.details, hasLength(2));
      h.respond(1, '89');
      await tester.pump();
      expect(h.available, '89.00');
      final manual = h.state.refresh(includeList: true);
      h.respond(2, '88');
      await manual;
      await tester.pump();
      expect(h.available, '88.00');
      await h.dispose();
    });

    testWidgets('${market.name} 会话在合并窗口内变化，新刷新不会被旧定时器吞掉', (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.submitted();
      await tester.pump(const Duration(milliseconds: 100));
      h.state.session = 'fixture-refreshed-session';
      h.state.submitted();
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.details, isEmpty);
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.details, hasLength(1));
      h.respond(0, '90');
      await tester.pump();
      expect(h.available, '90.00');
      await h.dispose();
    });

    testWidgets('${market.name} 较晚成交重新安排最终补查，近期刷新不被持续顺延', (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.submitted();
      await tester.pump(const Duration(milliseconds: 200));
      h.respond(0, '100');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3000));
      h.order('FILLED');
      await tester.pump(const Duration(milliseconds: 200));
      expect(h.details, hasLength(2));
      h.respond(1, '90');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.details, hasLength(2));
      await tester.pump(const Duration(milliseconds: 3200));
      expect(h.details, hasLength(3));
      h.respond(2, '89');
      await tester.pump();
      expect(h.available, '89.00');
      await h.dispose();
    });

    testWidgets('${market.name} 真实账户门禁阻止未登录及未开通 RWA 的余额请求和旧响应', (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.loggedIn = false;
      await h.state.refresh(includeList: true);
      h.state.submitted();
      await tester.pump(const Duration(seconds: 4));
      expect(h.details, isEmpty);
      expect(h.lists, isEmpty);
      h.state.loggedIn = true;
      if (market == MSXKlineMarketType.rwaFutures) {
        h.container
            .read(openFutureProvider.notifier)
            .updateIsOpen(coinType: market, isOpen: false);
        await h.state.refresh(includeList: true);
        expect(h.details, isEmpty);
        h.container
            .read(openFutureProvider.notifier)
            .updateIsOpen(coinType: market, isOpen: true);
      }
      final current = h.state.refresh(includeList: true);
      h.respond(0, '90');
      await current;
      await tester.pump();
      expect(h.available, '90.00');
      final stale = h.state.refresh(includeList: true);
      if (market == MSXKlineMarketType.rwaFutures) {
        h.container
            .read(openFutureProvider.notifier)
            .updateIsOpen(coinType: market, isOpen: false);
      } else {
        h.state.loggedIn = false;
      }
      h.respond(1, '100');
      await stale;
      await tester.pump();
      expect(h.available, '90.00');
      await h.dispose();
    });

    testWidgets('${market.name} 请求超时释放在途槽，期间合并的刷新继续执行', (tester) async {
      final h = await _Harness.mount(tester, market);
      final first = h.state.refresh();
      unawaited(h.state.refresh(includeList: true));
      await tester.pump(const Duration(seconds: 15));
      await first;
      expect(h.details, hasLength(2));
      h.respond(1, '90', listIndex: 0);
      await tester.pump();
      expect(h.available, '90.00');
      // 已超时的原始 Future 即使最终返回，也没有第二次写入机会。
      h.details[0].complete(_balance('100'));
      await tester.pump();
      expect(h.available, '90.00');
      await h.dispose();
    });

    testWidgets('${market.name} 网络失败保留余额，结算补查恢复，列表失败不阻断详情', (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.submitted();
      await tester.pump(const Duration(milliseconds: 200));
      h.details[0].completeError(StateError('fixture network error'));
      if (h.lists.isNotEmpty) {
        h.lists[0].completeError(StateError('fixture list error'));
      }
      await tester.pump();
      expect(h.available, '100.00');
      expect(h.container.read(h.provider).failedTradingBalanceCoins, {'usdt'});
      await tester.pump(const Duration(milliseconds: 3300));
      h.details[1].complete(_balance('90'));
      if (h.lists.length > 1) {
        h.lists[1].completeError(StateError('fixture list error'));
      }
      await tester.pump();
      expect(h.available, '90.00');
      expect(h.container.read(h.provider).failedTradingBalanceCoins, isEmpty);
      expect(tester.takeException(), isNull);
      await h.dispose();
    });

    for (final payload in <Map<String, dynamic>>[
      {},
      {'coin': ' ', 'availableBalanceBase': '0'},
      {'coin': 'btc', 'availableBalanceBase': '0'},
      {'coin': 'usdt', 'availableBalanceBase': ' '},
    ]) {
      testWidgets('${market.name} 无有效余额详情时清除旧余额，真实零正常显示 $payload',
          (tester) async {
        final h = await _Harness.mount(tester, market);
        final empty = h.state.refresh();
        h.details.single.complete(parseFuturesTradingBalanceDetail(payload));
        await empty;
        await tester.pump();
        expect(h.available, '--');
        expect(find.text('--'), findsOneWidget);
        expect(h.container.read(h.provider).balanceModelList, isEmpty);
        expect(h.container.read(h.provider).failedTradingBalanceCoins, isEmpty);

        final zero = h.state.refresh();
        h.details.last.complete(_balance('0'));
        await zero;
        await tester.pump();
        expect(h.available, '0.00');
        expect(find.text('0.00'), findsOneWidget);
        expect(h.container.read(h.provider).failedTradingBalanceCoins, isEmpty);
        await h.dispose();
      });
    }

    testWidgets('${market.name} 对应币种收到新 WS 余额后清除刷新失败状态', (tester) async {
      final h = await _Harness.mount(tester, market);
      final refresh = h.state.refresh();
      h.details.single.completeError(StateError('fixture detail failure'));
      await refresh;
      expect(h.container.read(h.provider).failedTradingBalanceCoins, {'usdt'});
      h.ws('0');
      await tester.pump();
      expect(h.available, '0.00');
      expect(h.container.read(h.provider).failedTradingBalanceCoins, isEmpty);
      await h.dispose();
    });
  }
  testWidgets('普通合约成功空列表清掉缓存及旧详情，请求失败不阻断空快照', (tester) async {
    final h = await _Harness.mount(tester, MSXKlineMarketType.uType);
    final request = h.state.refresh(includeList: true);
    h.details.single.completeError(StateError('fixture detail failure'));
    h.lists.single.complete([]);
    await request;
    await tester.pump();
    final state = h.container.read(h.provider);
    expect(state.balanceModelList, isEmpty);
    expect(state.balanceM.coin, isEmpty);
    expect(state.failedTradingBalanceCoins, isEmpty);
    expect(h.available, '--');
    await h.dispose();
  });

  testWidgets('普通合约列表只返回其他币种时不回退到旧结算币余额', (tester) async {
    final h = await _Harness.mount(tester, MSXKlineMarketType.uType);
    final request = h.state.refresh(includeList: true);
    h.details.single.complete(parseFuturesTradingBalanceDetail(null));
    h.lists.single.complete(parseFuturesTradingBalanceList([
      {..._balance('50').toMap(), 'coin': 'btc'},
    ]));
    await request;
    await tester.pump();
    final state = h.container.read(h.provider);
    expect(state.balanceModelList.single.coin, 'btc');
    expect(state.failedTradingBalanceCoins, isEmpty);
    expect(h.available, '--');
    await h.dispose();
  });

  for (final listFirst in [true, false]) {
    testWidgets('普通合约空列表和真实零详情可按任意顺序返回 listFirst=$listFirst', (tester) async {
      final h = await _Harness.mount(tester, MSXKlineMarketType.uType);
      final request = h.state.refresh(includeList: true);
      if (listFirst) {
        h.lists.single.complete([]);
        await tester.pump();
        expect(h.available, '--');
        h.details.single.complete(_balance('0'));
      } else {
        h.details.single.complete(_balance('0'));
        await tester.pump();
        expect(h.available, '0.00');
        h.lists.single.complete([]);
      }
      await request;
      await tester.pump();
      expect(h.available, '0.00');
      expect(h.container.read(h.provider).failedTradingBalanceCoins, isEmpty);
      await h.dispose();
    });

    testWidgets('普通合约空详情不影响同轮列表确认的零余额 listFirst=$listFirst', (tester) async {
      final h = await _Harness.mount(tester, MSXKlineMarketType.uType);
      final request = h.state.refresh(includeList: true);
      if (listFirst) {
        h.lists.single.complete([_balance('0')]);
        await tester.pump();
        expect(h.available, '0.00');
        h.details.single.complete(parseFuturesTradingBalanceDetail(null));
      } else {
        h.details.single.complete(parseFuturesTradingBalanceDetail(null));
        await tester.pump();
        expect(h.available, '--');
        h.lists.single.complete([_balance('0')]);
      }
      await request;
      await tester.pump();
      expect(h.available, '0.00');
      expect(h.container.read(h.provider).failedTradingBalanceCoins, isEmpty);
      await h.dispose();
    });
  }
  testWidgets('普通合约详情先返回立即显示，较慢列表晚到不覆盖详情', (tester) async {
    final h = await _Harness.mount(tester, MSXKlineMarketType.uType);
    final request = h.state.refresh(includeList: true);
    h.details[0].complete(_balance('90'));
    await tester.pump();
    await tester.pump();
    expect(h.available, '90.00');
    expect(find.text('90.00'), findsOneWidget);
    expect(h.lists[0].isCompleted, isFalse);
    h.lists[0].complete([_balance('100')]);
    await request;
    await tester.pump();
    expect(h.available, '90.00');
    expect(h.container.read(h.provider).balanceM.availableBalanceBase, '90');
    await h.dispose();
  });
}

// 挂载真实交易页 State，保留 Provider、余额 WS/成交/订单入口、计时和销毁时序。
// 仅隔离网络、账户/原生初始化与无关页面布局；余额计算使用生产 DataCenter。
class _Harness {
  _Harness(this.tester, this.market);
  final WidgetTester tester;
  final MSXKlineMarketType market;
  final container = ProviderContainer();
  final controller = MSXSymbolChangeController();
  final observer = LifecycleObserver();
  final key = GlobalKey<_PageState>();
  final details = <Completer<MSXFuturesBalanceModel>>[];
  final lists = <Completer<List<MSXFuturesBalanceModel>>>[];
  _PageState get state => key.currentState!;
  String get available => MSXFuturesDataCenter.getRealAvailableBalance(
      coinType: market, symbolM: container.read(provider).symbolM, scale: 2);
  StateNotifierProvider<MSXFuturesSateNotifier, MSXFuturesState> get provider =>
      futuresStateProvider(type: market);

  static Future<_Harness> mount(
      WidgetTester tester, MSXKlineMarketType market) async {
    final h = _Harness(tester, market);
    addTearDown(h.container.dispose);
    addTearDown(h.controller.dispose);
    addTearDown(h.observer.dispose);
    h.container
        .read(openFutureProvider.notifier)
        .updateIsOpen(coinType: market, isOpen: true);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        navigatorObservers: [h.observer],
        builder: (_, child) => Consumer(builder: (_, ref, __) {
          kGlobalRef = ref;
          return child!;
        }),
        home: _Page(h, key: h.key),
      ),
    ));
    h.state.select('btc_usdt');
    h.container.read(h.provider.notifier).updateBalanceM(_balance('100'));
    await tester.pump();
    return h;
  }

  void order(String status) =>
      state.didReceiveFuturesUserOrderData(MSXFuturesOrder(
          id: 'fixture-order',
          symbol: 'btc_usdt',
          orderSide: 'BUY',
          positionSide: 'LONG',
          state: status,
          origQty: '1000',
          executedQty: status == 'NEW' ? '0' : '500'));

  void ws(String amount) => state.didReceiveFuturesUserBalanceData(
      (MSXFuturesBalance.fromJson(_balance(amount).toMap())
        ..diagnosticWsTraceId = 'balance-ws-fixture'));

  void respond(int index, String amount, {int? listIndex}) {
    details[index].complete(_balance(amount));
    if (market == MSXKlineMarketType.uType) {
      lists[listIndex ?? index].complete([_balance(amount)]);
    }
  }

  Future<void> dispose() => tester.pumpWidget(const SizedBox());
}

class _Page extends MSXJCHomeFuturesPageList {
  _Page(this.h, {super.key})
      : super(
            coinType: h.market,
            openFuturesDrawer: (_) {},
            symbolChangeController: h.controller);
  final _Harness h;
  @override
  _PageState createState() => _PageState();
}

class _PageState extends MSX_JCHomeFuturesPageListState {
  bool loggedIn = true;
  String session = 'fixture-session-a';
  _Harness get h => (widget as _Page).h;
  @override
  void initializeTradingPage() {}
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
  @override
  bool get isUserLoggedIn => loggedIn;
  @override
  Object get balanceSessionKey => session;
  @override
  Future<MSXFuturesBalanceModel> loadTradingCoinBalance(String coin) {
    final response = Completer<MSXFuturesBalanceModel>();
    h.details.add(response);
    return response.future;
  }

  @override
  Future<List<MSXFuturesBalanceModel>> loadTradingBalanceList() {
    final response = Completer<List<MSXFuturesBalanceModel>>();
    h.lists.add(response);
    return response.future;
  }

  void select(String symbol, [Map<String, dynamic>? overrides]) =>
      applySymbolConfiguration(_symbol(symbol, overrides));
  void submitted() => scheduleTradingBalanceRefresh(confirmSettlement: true);
  Future<void> refresh({bool includeList = false}) =>
      refreshTradingBalances(includeList: includeList);

  @override
  Widget build(BuildContext context) {
    final provider = futuresStateProvider(type: widget.coinType);
    ref.watch(provider.select((s) => s.balanceM));
    ref.watch(provider.select((s) => s.balanceModelList));
    return Text(h.available);
  }
}
