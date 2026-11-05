import 'dart:async';
import 'dart:io';

import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_session_state.dart';
import 'package:msx/msx_home_futures/msx_futures_current_delegation_page.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_open_orders_cell.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_rwa/msx_rwa_futures_close_policy.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

const rwa = MSXKlineMarketType.rwaFutures;

MSXFuturesSymbolModel symbol(int id, String name) =>
    MSXFuturesSymbolModel.fromMap({
      'id': id,
      'symbol': name,
      'baseCoin': name.split('_').first,
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractSize': '0.001',
      'minQty': '1',
    });

MSXRwaSpotSession session(int id, String state) => MSXRwaSpotSession(
      symbolId: id,
      state: state,
      canPlaceOrder: state != 'CLOSED' && state != 'HALTED',
      serverTime: DateTime.utc(2026, 10, 29),
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
      sessions: const [],
    );

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
  });

  // 挂载真实当前委托页，通过服务作用域替换合约时段请求，默认测试不访问外部服务。
  Future<ProviderContainer> mount(
      WidgetTester tester, MSXRwaFuturesSessionLoader loader) async {
    final container = ProviderContainer(overrides: [
      rwaFuturesActionSessionPolicyProvider.overrideWithValue(
        MSXRwaFuturesClosePolicy(loader: loader),
      ),
    ]);
    addTearDown(container.dispose);
    container.read(hideOtherSymbolProvider.notifier).state = false;
    container.read(futuresStateProvider(type: rwa).notifier)
      ..updateAllSymbolList(
          [symbol(103, 'tsla_usdt'), symbol(104, 'aapl_usdt')])
      ..updateSymbol(symbol(103, 'tsla_usdt'))
      ..updateUnitType(MSXUnitType.cont)
      ..updateAllLimitMarketEntrustList([
        MSXFuturesOrderModel.fromMap({
          'id': 123,
          'symbol': 'aapl_usdt',
          'type': 'LIMIT',
          'side': 'BUY',
          'orderSide': 'OPEN',
          'origQty': '1000',
          'executedQty': '0',
          'price': '350',
          'leverage': 20,
          'positionSide': 'LONG',
        }),
      ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorKey: Global.navigatorKey,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          builder: EasyLoading.init(),
          home: Scaffold(body: Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            return CustomScrollView(slivers: [
              MSXJCFuturesCurrentDelegationPageWidget(
                coinType: rwa,
                symbolChangeCallBack: (_) {},
              ),
            ]);
          })),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return container;
  }

  // 直接调用真实列表 Cell 的点击回调，确认休市拦截发生在确认弹窗之前。
  void tapFollowUp(WidgetTester tester) {
    final cell =
        tester.widget<MSXJCOpenOrdersCell>(find.byType(MSXJCOpenOrdersCell));
    cell.trackingOrdersBlock!(cell.orderM);
  }

  for (final state in ['CLOSED', 'HALTED']) {
    testWidgets(
        '$state blocks follow-up and uses the order symbol rather than the header',
        (tester) async {
      final requests = <int>[];
      await mount(tester, (id) async {
        requests.add(id);
        return session(id, state);
      });
      tapFollowUp(tester);
      await tester.pumpAndSettle();
      expect(requests, [104]);
      expect(find.text('当前休市中，暂不支持市价交易'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets(
      'failed session lookup stops follow-up instead of opening confirmation',
      (tester) async {
    await mount(tester, (_) async => throw StateError('offline fixture'));
    tapFollowUp(tester);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MSXJCOpenOrdersCell));
    expect(find.text(Lt.of(context).webview_load_fail), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('header-confirmed closed state blocks before any session request',
      (tester) async {
    var requests = 0;
    final container = await mount(tester, (id) async {
      requests++;
      return session(id, 'REGULAR');
    });
    // 模拟顶部持有的目标币对状态；即使后续查询会返回开市，也不能绕过可见休市态。
    final listener =
        container.listen(rwaFuturesSessionClosedProvider(104), (_, __) {});
    addTearDown(listener.close);
    container.read(rwaFuturesSessionClosedProvider(104).notifier).state = true;
    await tester.tap(find.byKey(const ValueKey('follow-up-order-button')));
    await tester.pumpAndSettle();
    expect(requests, 0);
    expect(find.text('当前休市中，暂不支持市价交易'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
      'raw REGULAR state cannot bypass a session that has entered closed time',
      (tester) async {
    final start = DateTime.utc(2026, 10, 29, 12);
    await mount(
        tester,
        (id) async => MSXRwaSpotSession(
              symbolId: id,
              state: 'REGULAR',
              canPlaceOrder: true,
              serverTime: start,
              receivedAtMillis: DateTime.now().millisecondsSinceEpoch - 120000,
              sessions: [
                MSXRwaSpotSessionWindow(
                    session: MSXMarketSession.regular,
                    startAt: start.subtract(const Duration(hours: 1)),
                    endAt: start.add(const Duration(minutes: 1)),
                    tradable: true),
                MSXRwaSpotSessionWindow(
                    session: MSXMarketSession.closed,
                    startAt: start.add(const Duration(minutes: 1)),
                    endAt: start.add(const Duration(days: 1)),
                    tradable: false),
              ],
            ));
    await tester.tap(find.byKey(const ValueKey('follow-up-order-button')));
    await tester.pumpAndSettle();
    expect(find.text('当前休市中，暂不支持市价交易'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
      'open action is allowed but confirmation must recheck the latest session',
      (tester) async {
    var state = 'REGULAR';
    var requests = 0;
    await mount(tester, (id) async {
      requests++;
      return session(id, state);
    });
    final context = tester.element(find.byType(MSXJCOpenOrdersCell));
    Future<bool> allowed(MSXKlineMarketType market) =>
        canSubmitFuturesMarketAction(context,
            market: market,
            symbol: symbol(104, 'aapl_usdt'),
            isCurrent: () => true);
    expect(await allowed(rwa), isTrue);
    state = 'CLOSED';
    expect(await allowed(rwa), isFalse);
    expect(requests, 2);
    // 普通合约继续放行，不查 RWA session。
    expect(await allowed(MSXKlineMarketType.uType), isTrue);
    expect(requests, 2);
    await tester.pumpAndSettle();
    expect(find.text('当前休市中，暂不支持市价交易'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
      'duplicate clicks share one pending check and show no confirmation',
      (tester) async {
    final response = Completer<MSXRwaSpotSession?>();
    var requests = 0;
    await mount(tester, (id) {
      requests++;
      return response.future;
    });
    tapFollowUp(tester);
    tapFollowUp(tester);
    await tester.pump();
    expect(requests, 1);
    response.complete(session(104, 'CLOSED'));
    await tester.pumpAndSettle();
    expect(find.text('当前休市中，暂不支持市价交易'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
      'logout while checking prevents a later open result from continuing',
      (tester) async {
    final response = Completer<MSXRwaSpotSession?>();
    await mount(tester, (_) => response.future);
    tapFollowUp(tester);
    MSXUserInfoCase().setUserInfoCase = null;
    response.complete(session(104, 'REGULAR'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('confirmation and no-confirmation submission both recheck the session',
      () {
    final source =
        File('lib/msx_home_futures/msx_futures_current_delegation_page.dart')
            .readAsStringSync();
    final click = source.substring(
        source.indexOf('Future<void> _trackingOrders('),
        source.indexOf('Future<bool> _canFollowUpOrder('));
    expect(click.indexOf('await _canFollowUpOrder(orderM)'),
        lessThan(click.indexOf('showTrackingOrdersDialog(')));
    expect(click, contains('_fetchFollowUpOrder(model: orderM)'));
    final submit =
        source.substring(source.indexOf('Future<void> _fetchFollowUpOrder('));
    expect(submit.indexOf('await _canFollowUpOrder(model)'),
        lessThan(submit.indexOf('.followUpOrder(')));
  });
}
