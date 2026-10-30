import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_session_state.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_buy_sell_button.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const rwa = MSXKlineMarketType.rwaFutures;

MSXFuturesSymbolModel symbol(int id) => MSXFuturesSymbolModel.fromMap({
      'id': id,
      'symbol': 'aapl_usdt',
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractSize': '0.001',
      'minQty': '1',
    });

void main() {
  final submissions = <bool>[];
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    submissions.clear();
  });

  // 只挂载真实买卖按钮，使用本地 Provider 状态替代 session 请求，隔离网络和交易。
  Future<ProviderContainer> mount(WidgetTester tester,
      {MSXKlineMarketType market = rwa,
      MSXFuturesOrderType type = MSXFuturesOrderType.MARKET,
      MSXPositionDirection side = MSXPositionDirection.OPEN}) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(futuresStateProvider(type: market).notifier)
      ..updateSymbol(symbol(104))
      ..updateUnitType(MSXUnitType.cont)
      ..updateOrderType(type)
      ..updateOrderSide(side);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            return MSXJCHomeFuturesPageState(
              coinType: market,
              child: MSXJCFuturesBuySellButtonWidget(
                addOrderCallback: submissions.add,
              ),
            );
          })),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return container;
  }

  Finder button(WidgetTester tester, bool buy,
      {MSXPositionDirection side = MSXPositionDirection.OPEN}) {
    final context =
        tester.element(find.byType(MSXJCFuturesBuySellButtonWidget));
    final strings = Lt.of(context);
    final title = side == MSXPositionDirection.OPEN
        ? (buy
            ? strings.futures_buy_open_long
            : strings.futures_sell_open_short)
        : (buy
            ? strings.futures_buy_close_short
            : strings.futures_sell_close_long);
    return find
        .ancestor(of: find.text(title), matching: find.byType(InkWell))
        .first;
  }

  for (final side in MSXPositionDirection.values) {
    testWidgets('closed RWA market disables both ${side.name} buttons and taps',
        (tester) async {
      final container = await mount(tester, side: side);
      container.read(rwaFuturesSessionClosedProvider(104).notifier).state =
          true;
      await tester.pumpAndSettle();
      for (final buy in [true, false]) {
        final target = button(tester, buy, side: side);
        expect(tester.widget<InkWell>(target).onTap, isNull);
        final context = tester.element(target);
        final expected = MSXGeneralButtonVisual.resolve(
          colors: context.cvColors(),
          style: buy ? MSXGeneralButtonStyle.green : MSXGeneralButtonStyle.red,
          enabled: false,
          pressed: false,
        );
        final background = tester.widget<AnimatedContainer>(find.descendant(
          of: target,
          matching: find.byType(AnimatedContainer),
        ));
        expect((background.decoration as BoxDecoration).color,
            expected.background);
        await tester.tap(target);
      }
      expect(submissions, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'switching limit to market and back recomputes button eligibility',
      (tester) async {
    final container = await mount(tester, type: MSXFuturesOrderType.LIMIT);
    container.read(rwaFuturesSessionClosedProvider(104).notifier).state = true;
    // 顶部仍监听时段；限价单按钮无需监听休市状态，也不能让缓存提前释放。
    final listener =
        container.listen(rwaFuturesSessionClosedProvider(104), (_, __) {});
    addTearDown(listener.close);
    for (final type in [
      MSXFuturesOrderType.LIMIT,
      MSXFuturesOrderType.MARKET,
      MSXFuturesOrderType.LIMIT
    ]) {
      container
          .read(futuresStateProvider(type: rwa).notifier)
          .updateOrderType(type);
      await tester.pumpAndSettle();
      for (final buy in [true, false]) {
        expect(tester.widget<InkWell>(button(tester, buy)).onTap != null,
            type != MSXFuturesOrderType.MARKET);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('reopening enables market buttons without changing order type',
      (tester) async {
    final container = await mount(tester);
    for (final closed in [true, false]) {
      container.read(rwaFuturesSessionClosedProvider(104).notifier).state =
          closed;
      await tester.pumpAndSettle();
      for (final buy in [true, false]) {
        expect(
            tester.widget<InkWell>(button(tester, buy)).onTap != null, !closed);
      }
    }
    await tester.tap(button(tester, true));
    expect(submissions, [true]);
    // 推进既有按钮的 500ms 防连点窗口，确保测试结束时没有遗留定时器。
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  });

  testWidgets('closed state belongs to its symbol and does not disable another',
      (tester) async {
    final container = await mount(tester);
    container.read(rwaFuturesSessionClosedProvider(999).notifier).state = true;
    await tester.pumpAndSettle();
    expect(tester.widget<InkWell>(button(tester, true)).onTap, isNotNull);
    expect(tester.widget<InkWell>(button(tester, false)).onTap, isNotNull);
  });

  testWidgets('ordinary market orders remain enabled', (tester) async {
    final container = await mount(tester, market: MSXKlineMarketType.uType);
    container.read(rwaFuturesSessionClosedProvider(104).notifier).state = true;
    await tester.pumpAndSettle();
    for (final buy in [true, false]) {
      expect(tester.widget<InkWell>(button(tester, buy)).onTap, isNotNull);
    }
  });

  testWidgets('session eligibility never bypasses existing order permission',
      (tester) async {
    final container = await mount(tester, type: MSXFuturesOrderType.LIMIT);
    final notifier = container.read(futuresStateProvider(type: rwa).notifier);
    for (final allowed in [false, true]) {
      notifier.updateIsCanPlaceOrder(allowed);
      await tester.pumpAndSettle();
      for (final buy in [true, false]) {
        expect(
            tester.widget<InkWell>(button(tester, buy)).onTap != null, allowed);
      }
    }
    expect(tester.takeException(), isNull);
  });

  test('session state is released when its last listener is disposed',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final listener =
        container.listen(rwaFuturesSessionClosedProvider(104), (_, __) {});
    container.read(rwaFuturesSessionClosedProvider(104).notifier).state = true;
    expect(container.read(rwaFuturesSessionClosedProvider(104)), isTrue);
    listener.close();
    await container.pump();
    expect(container.read(rwaFuturesSessionClosedProvider(104)), isFalse);
  });

  testWidgets('logged-out users retain the login entry while RWA is closed',
      (tester) async {
    MSXUserInfoCase().setUserInfoCase = null;
    final container = await mount(tester);
    container.read(rwaFuturesSessionClosedProvider(104).notifier).state = true;
    await tester.pumpAndSettle();
    final context =
        tester.element(find.byType(MSXJCFuturesBuySellButtonWidget));
    final entries = find.ancestor(
        of: find.text(Lt.of(context).login), matching: find.byType(InkWell));
    expect(entries, findsNWidgets(2));
    for (final entry in tester.widgetList<InkWell>(entries)) {
      expect(entry.onTap, isNotNull);
    }
    expect(submissions, isEmpty);
  });

  test('header publishes only the validated session to the shared symbol state',
      () {
    final source =
        File('lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart')
            .readAsStringSync();
    final publish = source.indexOf('notifier).state = closed;');
    expect(publish,
        greaterThan(source.indexOf('requestId != _rwaSessionRequest')));
    expect(source, contains('rwaFuturesSessionClosedProvider(symbolId)'));
    expect(source, contains('isRwaFuturesSessionClosed(activeSession, now)'));
  });
}
