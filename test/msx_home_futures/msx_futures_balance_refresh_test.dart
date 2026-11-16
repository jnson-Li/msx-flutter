import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

MSXFuturesSymbolModel _symbol(String name) => MSXFuturesSymbolModel.fromMap({
      'symbol': name,
      'baseCoin': name.split('_').first,
      'quoteCoin': 'usdt',
      'contractSize': '0.001',
      'minQty': '1',
      'underlyingType': 'U_BASED',
      'initPositionType': 'CROSSED',
      'initLeverage': 10,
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
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
  ]) {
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

    testWidgets('${market.name} 诊断关联 WS、HTTP 丢弃原因与结算窗口，不泄露余额',
        (tester) async {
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
          expect(lines.any((line) => line.contains('balance.websocket.page.applied') &&
              line.contains('wsTrace=balance-ws-fixture') &&
              line.contains('availableBalanceBaseChanged=true')), isTrue);
          expect(lines.any((line) => line.contains('balance.http.detail.ignored') &&
              line.contains('reason=newer-balance-event')), isTrue);
          expect(lines.any((line) => line.contains('balance.settlement.confirmation') &&
              line.contains('balanceWsReceived=true') &&
              line.contains('balanceWsCount=1')), isTrue);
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
          expect(lines.any((line) => line.contains('balance.settlement.confirmation') &&
              line.contains('balanceWsReceived=false') &&
              line.contains('balanceWsCount=0')), isTrue);
        }
        expect(h.available, '80.00');
        await h.dispose();
      } finally {
        debugPrint = oldPrint;
      }
    });

    testWidgets('${market.name} WS 已更新后仍补查最终余额，后续手动刷新保持可用',
        (tester) async {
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

    testWidgets('${market.name} 会话在合并窗口内变化，新刷新不会被旧定时器吞掉',
        (tester) async {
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

    testWidgets('${market.name} 较晚成交重新安排最终补查，近期刷新不被持续顺延',
        (tester) async {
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

    testWidgets('${market.name} 真实账户门禁阻止未登录及未开通 RWA 的余额请求和旧响应',
        (tester) async {
      final h = await _Harness.mount(tester, market);
      h.state.loggedIn = false;
      await h.state.refresh(includeList: true);
      h.state.submitted();
      await tester.pump(const Duration(seconds: 4));
      expect(h.details, isEmpty);
      expect(h.lists, isEmpty);
      h.state.loggedIn = true;
      if (market == MSXKlineMarketType.rwaFutures) {
        h.container.read(openFutureProvider.notifier).updateIsOpen(
            coinType: market, isOpen: false);
        await h.state.refresh(includeList: true);
        expect(h.details, isEmpty);
        h.container.read(openFutureProvider.notifier).updateIsOpen(
            coinType: market, isOpen: true);
      }
      final current = h.state.refresh(includeList: true);
      h.respond(0, '90');
      await current;
      await tester.pump();
      expect(h.available, '90.00');
      final stale = h.state.refresh(includeList: true);
      if (market == MSXKlineMarketType.rwaFutures) {
        h.container.read(openFutureProvider.notifier).updateIsOpen(
            coinType: market, isOpen: false);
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
      await tester.pump(const Duration(milliseconds: 3300));
      h.details[1].complete(_balance('90'));
      if (h.lists.length > 1) {
        h.lists[1].completeError(StateError('fixture list error'));
      }
      await tester.pump();
      expect(h.available, '90.00');
      expect(tester.takeException(), isNull);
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
    h.container.read(openFutureProvider.notifier).updateIsOpen(
        coinType: market, isOpen: true);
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

  void select(String symbol) => applySymbolConfiguration(_symbol(symbol));
  void submitted() => scheduleTradingBalanceRefresh(confirmSettlement: true);
  Future<void> refresh({bool includeList = false}) =>
      refreshTradingBalances(includeList: includeList);

  @override
  Widget build(BuildContext context) {
    ref.watch(
        futuresStateProvider(type: widget.coinType).select((s) => s.balanceM));
    return Text(h.available);
  }
}
