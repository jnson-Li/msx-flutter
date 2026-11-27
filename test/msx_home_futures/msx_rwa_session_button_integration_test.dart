import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_session_state.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_buy_sell_button.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_header_market.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

const _market = MSXKlineMarketType.rwaFutures;
Map<String, dynamic> _response(String state, bool allowed, {int id = 104}) => {
      'symbolId': id,
      'state': state,
      'canPlaceOrder': allowed,
      'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
    };
MSXFuturesSymbolModel _symbol(int id) => MSXFuturesSymbolModel.fromMap({
      'id': id,
      'symbol': 'aapl_$id',
      'pair': 'aapl_usdt',
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractSize': '0.001',
      'minQty': '1',
      'contractType': 'PERPETUAL',
    });

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
  });

  // 完整挂载生产顶部和买卖按钮，只替换会话仓库响应。
  // 不在测试中给时段/限制 Provider 赋值；写入、刷新和旧响应丢弃必须由真实顶部执行。
  for (final side in MSXPositionDirection.values) {
    for (final scenario in [
      const _Scenario(
          state: 'REGULAR',
          permission: false,
          general: true,
          label: '不可交易',
          tag: '盘中'),
      const _Scenario(
          state: 'CLOSED',
          permission: true,
          general: true,
          label: '休市中',
          tag: '休市'),
      const _Scenario(
          state: 'CLOSED',
          permission: false,
          general: false,
          label: '休市中',
          tag: '休市'),
      const _Scenario(
          state: 'HALTED',
          permission: false,
          general: true,
          // 停牌拦截所有订单类型，按钮文案用 pause_trade，不再复用权限限制的「不可交易」。
          label: '暂停交易',
          tag: '停牌'),
    ]) {
      testWidgets(
          '$side ${scenario.state} permission=${scenario.permission} general=${scenario.general}',
          (tester) async {
        final h = _Harness(tester, side: side, general: scenario.general);
        h.repository.load =
            (_) async => _response(scenario.state, scenario.permission);
        await h.mount();
        expect(h.repository.calls, [104]);
        expect(
            h.container.read(rwaFuturesMarketSessionProvider(104)),
            scenario.state == 'CLOSED'
                ? MSXMarketSession.closed
                : scenario.state == 'REGULAR'
                    ? MSXMarketSession.regular
                    : scenario.state == 'HALTED'
                        ? MSXMarketSession.halted
                        : MSXMarketSession.nonTrading);
        expect(h.container.read(rwaFuturesSessionClosedProvider(104)), isTrue);
        expect(find.text(scenario.tag), findsOneWidget);
        for (final key in h.keys) {
          final target = find.byKey(key);
          expect(
              find.descendant(of: target, matching: find.text(scenario.label)),
              findsOneWidget);
          expect(tester.widget<InkWell>(target).onTap, isNull);
          await tester.tap(target);
        }
        expect(h.submissions, isEmpty);
        await h.dispose();
      });
    }
  }

  testWidgets('真实刷新链路 CLOSED→REGULAR受限→REGULAR允许，门禁不变时文案也更新', (tester) async {
    final h = _Harness(tester);
    h.repository.load = (_) async => _response('CLOSED', false);
    await h.mount();
    expect(find.text('休市中'), findsNWidgets(2));
    h.repository.load = (_) async => _response('REGULAR', false);
    await h.refresh();
    expect(find.text('盘中'), findsOneWidget);
    expect(find.text('休市中'), findsNothing);
    expect(find.text('不可交易'), findsNWidgets(2));
    expect(h.container.read(rwaFuturesSessionClosedProvider(104)), isTrue);
    h.repository.load = (_) async => _response('REGULAR', true);
    await h.refresh();
    expect(find.text('不可交易'), findsNothing);
    expect(h.container.read(rwaFuturesSessionClosedProvider(104)), isFalse);
    expect(tester.widget<InkWell>(find.byKey(h.keys.first)).onTap, isNotNull);
    await tester.tap(find.byKey(h.keys.first));
    expect(h.submissions, [true]);
    expect(h.repository.calls, [104, 104, 104]);
    await h.dispose();
  });

  testWidgets('休市仍沿用原限价单规则，不因文案改动禁用限价委托', (tester) async {
    final h = _Harness(tester, type: MSXFuturesOrderType.LIMIT);
    h.repository.load = (_) async => _response('CLOSED', false);
    await h.mount();
    expect(find.text('休市'), findsOneWidget);
    expect(find.text('休市中'), findsNothing);
    expect(find.text('不可交易'), findsNothing);
    for (final key in h.keys) {
      expect(tester.widget<InkWell>(find.byKey(key)).onTap, isNotNull);
    }
    await h.dispose();
  });

  for (final failure in ['empty', 'error']) {
    testWidgets('$failure 刷新保留已确认的真实休市状态', (tester) async {
      final h = _Harness(tester);
      h.repository.load = (_) async => _response('CLOSED', false);
      await h.mount();
      h.repository.load = (_) async {
        if (failure == 'error') throw StateError('fixture unavailable');
        return null;
      };
      await h.refresh();
      expect(find.text('休市'), findsOneWidget);
      expect(find.text('休市中'), findsNWidgets(2));
      expect(h.container.read(rwaFuturesSessionClosedProvider(104)), isTrue);
      await h.dispose();
    });
  }

  testWidgets('切币后旧 session 响应不能发布状态或覆盖新币对按钮', (tester) async {
    final h = _Harness(tester);
    final old = Completer<Map<String, dynamic>?>();
    h.repository.load = (id) => id == 104
        ? old.future
        : Future.value(_response('CLOSED', false, id: id));
    await h.mount();
    h.notifier.updateSymbol(_symbol(105));
    await tester.pumpAndSettle();
    expect(h.repository.calls, [104, 105]);
    expect(h.container.read(rwaFuturesMarketSessionProvider(105)),
        MSXMarketSession.closed);
    expect(find.text('休市中'), findsNWidgets(2),
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((e) => e.data)
            .join(' | '));
    old.complete(_response('REGULAR', false));
    await tester.pumpAndSettle();
    expect(h.container.read(rwaFuturesMarketSessionProvider(105)),
        MSXMarketSession.closed);
    expect(find.text('休市中'), findsNWidgets(2));
    expect(find.text('不可交易'), findsNothing);
    await h.dispose();
  });

  testWidgets('销毁后在途 session 不再发布或启动后续请求', (tester) async {
    final h = _Harness(tester);
    final response = Completer<Map<String, dynamic>?>();
    h.repository.load = (_) => response.future;
    await h.mount();
    final listener =
        h.container.listen(rwaFuturesMarketSessionProvider(104), (_, __) {});
    addTearDown(listener.close);
    await tester.pumpWidget(const SizedBox());
    response.complete(_response('CLOSED', false));
    await tester.pump(const Duration(seconds: 3));
    expect(h.container.read(rwaFuturesMarketSessionProvider(104)), isNull);
    expect(h.repository.calls, [104]);
    expect(tester.takeException(), isNull);
  });
}

class _Repository extends MSXFuturesRepository {
  _Repository() : super(type: _market);
  final calls = <int>[];
  late Future<Map<String, dynamic>?> Function(int) load;
  @override
  Future<MSXRwaSpotSession?> rwaContractSession({required int symbolId}) async {
    calls.add(symbolId);
    return MSXRwaSpotSession.parse(await load(symbolId),
        receivedAtMillis: DateTime.now().millisecondsSinceEpoch);
  }
}

class _Harness {
  _Harness(this.tester,
      {this.side = MSXPositionDirection.OPEN,
      this.general = true,
      this.type = MSXFuturesOrderType.MARKET}) {
    container = ProviderContainer(overrides: [
      rwaFuturesHeaderSessionRepositoryProvider(_market)
          .overrideWithValue(repository)
    ]);
    addTearDown(container.dispose);
    addTearDown(observer.dispose);
    notifier.updateSymbol(_symbol(104));
    notifier.updateUnitType(MSXUnitType.cont);
    notifier.updateOrderSide(side);
    notifier.updateOrderType(type);
    notifier.updateIsCanPlaceOrder(general);
  }
  final WidgetTester tester;
  final MSXPositionDirection side;
  final bool general;
  final MSXFuturesOrderType type;
  final repository = _Repository();
  final observer = LifecycleObserver();
  late final ProviderContainer container;
  final submissions = <bool>[];
  final keys = [
    MSXJCFuturesBuySellButtonWidget.buyButtonKey,
    MSXJCFuturesBuySellButtonWidget.sellButtonKey
  ];
  MSXFuturesSateNotifier get notifier =>
      container.read(futuresStateProvider(type: _market).notifier);

  Future<void> mount() async {
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            navigatorObservers: [observer],
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            builder: (_, child) => Consumer(builder: (_, ref, __) {
              kGlobalRef = ref;
              return child!;
            }),
            home: Scaffold(
                body: MSXJCHomeFuturesPageState(
                    coinType: _market,
                    child: SingleChildScrollView(
                        child: Column(children: [
                      MSXJCFuturesHeadMarketWidget(
                          coinType: _market,
                          jcMiniKlinePosition: MSXJCMiniKlinePosition.none,
                          onMiniKlineClick: (_) {}),
                      MSXJCFuturesBuySellButtonWidget(
                          addOrderCallback: submissions.add),
                    ])))),
          )),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> refresh() async {
    container.read(rwaMarketStateRefreshProvider.notifier).state++;
    await tester.pumpAndSettle();
  }

  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }
}

class _Scenario {
  const _Scenario(
      {required this.state,
      required this.permission,
      required this.general,
      required this.label,
      required this.tag});
  final String state;
  final bool permission;
  final bool general;
  final String label;
  final String tag;
}
