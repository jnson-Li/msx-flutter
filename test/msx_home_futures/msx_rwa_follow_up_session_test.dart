import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'dart:async';

import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global, kGlobalRef;
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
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
import 'package:msx/msx_tracker/msx_user_tracker.dart';

// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'order_action_test_mmkv.dart';

const rwa = MSXKlineMarketType.rwaFutures;

MSXFuturesSymbolModel symbol(int id, String name) =>
    MSXFuturesSymbolModel.fromMap({
      'id': id,
      'symbol': name,
      'baseCoin': name.split('_').first,
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractType': 'PERPETUAL',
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
      WidgetTester tester, MSXRwaFuturesSessionLoader loader, {
      MSXKlineMarketType market = rwa,
      List<MSXFuturesOrderModel> extraOrders = const [],
      List<MSXFuturesOrderModel> protections = const [],
      List<MSXFuturesOrderModel> plans = const [],
      List<MSXFuturesOrderModel> tracks = const [],
      MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor,
    }) async {
    final container = ProviderContainer(overrides: [
      rwaFuturesActionSessionPolicyProvider.overrideWithValue(
        MSXRwaFuturesClosePolicy(loader: loader),
      ),
    ]);
    addTearDown(container.dispose);
    container.read(hideOtherSymbolProvider.notifier).state = false;
    container.read(futuresStateProvider(type: rwa).notifier)
      ..updateAllSymbolList([symbol(103, 'tsla_usdt'), symbol(104, 'aapl_usdt')])
      ..updateSymbol(symbol(103, 'tsla_usdt'));
    if (market != rwa) {
      container.read(futuresStateProvider(type: market).notifier)
        ..updateAllSymbolList([symbol(20, 'btc_usdt')])
        ..updateSymbol(symbol(20, 'btc_usdt'));
    }
    container.read(futuresStateProvider(type: market).notifier)
      ..updateAllStopPLEntrustList(protections)
      ..updateAllPlanEntrustList(plans)
      ..updateAllTrackOrdersList(tracks)
      ..updateUnitType(MSXUnitType.cont)
      ..updateAllLimitMarketEntrustList([
        MSXFuturesOrderModel.fromMap({
          'id': 123,
          'assetType': 1,
          'symbol': 'aapl_usdt',
          'type': 'LIMIT',
          'state': 'NEW',
          'side': 'BUY',
          'orderSide': 'OPEN',
          'origQty': '1000',
          'executedQty': '0',
          'price': '350',
          'leverage': 20,
          'positionSide': 'LONG',
        }),
        ...extraOrders,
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
                coinType: market,
                repositoryFor: repositoryFor,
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

  testWidgets('普通合约页的 RWA 委托按实际品种检查休市', (tester) async {
    final requests = <int>[];
    await mount(tester, (id) async {
      requests.add(id);
      return session(id, 'CLOSED');
    }, market: MSXKlineMarketType.uType);
    final cell = tester.widget<MSXJCOpenOrdersCell>(find.byType(MSXJCOpenOrdersCell));
    expect(cell.coinType, rwa);
    expect(find.text('永续'), findsOneWidget);
    expect(find.textContaining('RWA 永续'), findsNothing);
    tapFollowUp(tester);
    await tester.pumpAndSettle();
    expect(requests, [104]);
    expect(find.byType(Dialog), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('普通和 RWA 委托重号时拦截只接收编号的追单和撤单',
      (tester) async {
    final peer = MSXFuturesOrderModel.fromMap({
      'id': 123, 'assetType': 0, 'symbol': 'btc_usdt',
    });
    final calls = <int>[];
    var writes = 0;
    await mount(tester, (id) async {
      calls.add(id);
      return session(id, 'REGULAR');
    }, market: MSXKlineMarketType.uType, extraOrders: [peer],
        repositoryFor: (market) {
      writes++;
      return MSXFuturesRepository(type: market);
    });
    final rwaCell = tester.widgetList<MSXJCOpenOrdersCell>(
        find.byType(MSXJCOpenOrdersCell)).first;
    expect(rwaCell.orderM.assetType, 1);
    rwaCell.trackingOrdersBlock!(rwaCell.orderM);
    rwaCell.cancelEntrustBlock!(rwaCell.orderM);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(writes, 0);
    expect(find.byType(Dialog), findsNothing);
  });

  for (final assetType in [0, 1]) {
    for (final response in <int, Object?>{0: false, 200: '321', 400: true}.entries) {
      testWidgets('交易页单笔撤单按业务码 ${response.key} 品种 $assetType',
          (tester) async {
        final writes = <RequestOptions>[];
        final dio = Dio()
          ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
            writes.add(request);
            handler.resolve(Response(
              requestOptions: request,
              statusCode: 200,
              data: {'code': response.key, 'data': response.value},
            ));
          }));
        addTearDown(dio.close);
        final client = MSXRequest.forTesting(dio, host: 'fixture.invalid');
        await mount(tester, (id) async => session(id, 'CLOSED'),
            market: MSXKlineMarketType.uType,
            extraOrders: [
              MSXFuturesOrderModel.fromMap({
                'id': 456, 'assetType': 0, 'symbol': 'btc_usdt',
                'type': 'LIMIT', 'state': 'NEW', 'origQty': '1',
              }),
            ],
            repositoryFor: (market) => MSXFuturesRepository(
                type: market, positionOrderRequest: client));
        final finder = find.byWidgetPredicate((widget) =>
            widget is MSXJCOpenOrdersCell && widget.orderM.assetType == assetType);
        final strings = Lt.of(tester.element(finder));
        final cell = tester.widget<MSXJCOpenOrdersCell>(finder);
        cell.cancelEntrustBlock!(cell.orderM);
        await tester.pumpAndSettle();
        expect(writes.single.uri.path, '/ex/future-u/trade/order-entrust/cancel');
        expect(writes.single.queryParameters['id'], assetType == 0 ? '456' : '123');
        expect(writes.single.queryParameters['type'], 'ORDER');
        expect(find.text(strings.spot_order_canceled),
            response.key == 400 ? findsNothing : findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
      });
    }
  }

  for (final scenario in ['success', 'filtered', 'partial', 'unknown', 'business error', 'account changed']) {
    testWidgets('合约全撤覆盖账户四类订单 $scenario', (tester) async {
      const ordinary = MSXKlineMarketType.uType;
      final received = <RequestOptions>[];
      final sessionChecks = <int>[];
      final dio = Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          received.add(options);
          final protection = options.uri.path.endsWith('/cancel-all-profit-stop');
          final bool? result = protection && scenario == 'unknown'
              ? null
              : !(protection && scenario == 'partial');
          handler.resolve(Response(requestOptions: options, statusCode: 200,
              data: protection && scenario == 'business error'
                  ? {'rc': 1, 'mc': 'ORDER_008', 'ma': <String>[]}
                  : {'rc': 0, 'result': result}));
        }));
      addTearDown(dio.close);
      final client = MSXRequest.forTesting(dio, host: 'fixture.invalid');
      final container = await mount(tester, (id) async {
        sessionChecks.add(id);
        return session(id, 'CLOSED');
      }, market: ordinary,
          repositoryFor: (market) => MSXFuturesRepository(
              type: market, positionOrderRequest: client));
      final page = find.byType(MSXJCFuturesCurrentDelegationPageWidget);
      final strings = Lt.of(tester.element(page));
      if (scenario == 'filtered') {
        container.read(hideOtherSymbolProvider.notifier).state = true;
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(strings.spot_cancel_all));
      await tester.pumpAndSettle();
      expect(find.text(strings.jc_batch_cancellation), findsOneWidget);
      expect(find.text(strings.spot_cancel_all_ordering_tip), findsOneWidget);
      expect(find.textContaining(strings.futures_cancel_include_protection),
          findsNothing);
      expect(find.textContaining(
          '${strings.futures_ordinary_contracts} / ${strings.home_rwa_futures}'),
          findsNothing);
      if (scenario == 'account changed') {
        MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'other-fixture');
      }
      await tester.tap(find.text(strings.yes).last);
      await tester.pumpAndSettle();
      if (scenario == 'account changed') {
        expect(received, isEmpty);
      } else {
        expect(received.map((r) => r.uri.path), [
          '/ex/future-u/trade/order/cancel-all',
          '/ex/future-u/trade/entrust/cancel-all-plan',
          '/ex/future-u/trade/entrust/cancel-all-track',
          '/ex/future-u/trade/entrust/cancel-all-profit-stop',
        ]);
        for (final request in received) {
          expect(request.queryParameters, isEmpty);
          expect(request.data, {'symbol': ''});
          expect(request.contentType, 'application/json');
        }
        expect(find.text(strings.spot_all_order_cancel),
            scenario == 'business error' ? findsNothing : findsOneWidget);
        if (scenario == 'business error') {
          expect(find.text(strings.futures_cancel_unconfirmed(strings.futures_tp_sl)),
              findsOneWidget);
          expect(find.text(strings.futures_cancel_confirmed(
              [strings.futures_current_limit, strings.futures_trigger, strings.futures_tracking]
                  .join(' / '))), findsOneWidget);
          await tester.tap(find.text(strings.confirm));
          await tester.pumpAndSettle();
        }
      }
      expect(sessionChecks, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('当前委托保留列表并提示快照未同步，恢复后清除提示', (tester) async {
    final container = await mount(tester, (id) async => session(id, 'REGULAR'));
    final notifier = container.read(futuresStateProvider(type: rwa).notifier);
    final strings = Lt.of(tester.element(find.byType(MSXJCFuturesCurrentDelegationPageWidget)));
    final notice = find.text(strings.futures_current_orders_out_of_sync);
    expect(notice, findsNothing);

    notifier.setCurrentOrdersStale(MSXFuturesEntrustTabType.plan, true);
    await tester.pump();
    expect(notice, findsNothing);

    notifier.setCurrentOrdersStale(MSXFuturesEntrustTabType.limit, true);
    await tester.pump();
    expect(notice, findsOneWidget);
    expect(find.byType(MSXJCOpenOrdersCell), findsOneWidget);

    notifier.setCurrentOrdersStale(MSXFuturesEntrustTabType.limit, false);
    await tester.pump();
    expect(notice, findsNothing);
  });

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

  for (final scenario in ['true', 'false', 'null', 'legacy', 'partial', 'filled', 'filled-quantity', 'cancelled',
      'collision', 'missing', 'account-changed', 'removed-while-reading', 'quantity-changed', 'skip-confirmation']) {
    testWidgets('追单确认后复核委托和会话并展示实际结果 $scenario', (tester) async {
      const ordinary = MSXKlineMarketType.uType;
      final skipConfirmation = scenario == 'skip-confirmation';
      final previousMmkv = MMKVPluginPlatform.instance;
      MMKVPluginPlatform.instance = OrderActionTestMmkv(preference: skipConfirmation);
      addTearDown(() => MMKVPluginPlatform.instance = previousMmkv);
      await MSXMMKVUtil.initialize(rootDir: 'follow-up-order-fixture');
      final tracker = MSXUserBehaviorTracker();
      tracker.setQueueWriteHook((_) async => throw StateError('fixture storage'));
      addTearDown(() => tracker.setQueueWriteHook(null));
      final dio = Dio();
      addTearDown(dio.close);
      final client = MSXRequest.forTesting(dio, host: 'fixture.invalid');
      final reads = <RequestOptions>[];
      final writes = <RequestOptions>[];
      RequestInterceptorHandler? pending;
      RequestOptions? pendingOptions;
      final order = {
        'id': 123, 'assetType': 1, 'symbol': 'aapl_usdt',
        'state': scenario == 'filled' ? 'FILLED'
            : scenario == 'cancelled' ? 'CANCELED'
            : ['partial', 'filled-quantity'].contains(scenario) ? 'PARTIALLY_FILLED' : 'NEW',
        'origQty': scenario == 'quantity-changed' ? '2000' : '1000',
        'executedQty': scenario == 'filled-quantity' ? '1000'
            : scenario == 'partial' ? '1' : '0',
      };
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        if (options.method == 'GET') {
          reads.add(options);
          if (scenario == 'removed-while-reading') {
            pending = handler;
            pendingOptions = options;
            return;
          }
          handler.resolve(Response(requestOptions: options, statusCode: 200,
              data: {'rc': 0, 'result': {'items': [
                if (scenario != 'missing') order,
                if (scenario == 'collision')
                  {...order, 'symbol': 'other_usdt'},
              ]}}));
          return;
        }
        writes.add(options);
        final Object? result = scenario == 'null' ? null
            : scenario == 'legacy' ? 'new-order-id' : scenario == 'true' || scenario == 'partial' || skipConfirmation;
        handler.resolve(Response(requestOptions: options, statusCode: 200,
            data: {'rc': 0, 'result': result}));
      }));
      final container = await mount(tester, (id) async => session(id, 'REGULAR'),
          market: ordinary, repositoryFor: (type) => MSXFuturesRepository(
              type: type, positionOrderRequest: client));
      final strings = Lt.of(tester.element(find.byType(MSXJCOpenOrdersCell)));
      tapFollowUp(tester);
      await tester.pumpAndSettle();
      if (skipConfirmation) {
        expect(find.byType(Dialog), findsNothing);
      } else {
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.text('AAPLUSDT 永续'), findsOneWidget);
        expect(find.textContaining('RWA 永续'), findsNothing);
        if (scenario == 'account-changed') {
          MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'another-fixture-session');
        }
        await tester.tap(find.text(strings.jc_sure));
      }
      if (scenario == 'removed-while-reading') {
        await tester.pump(const Duration(milliseconds: 100));
        expect(pending, isNotNull);
        container.read(futuresStateProvider(type: ordinary).notifier)
            .updateAllLimitMarketEntrustList([]);
        pending!.resolve(Response(requestOptions: pendingOptions!, statusCode: 200,
            data: {'rc': 0, 'result': {'items': [order]}}));
      }
      await tester.pumpAndSettle();
      final submitted = ['true', 'legacy', 'partial'].contains(scenario) || skipConfirmation ||
          scenario == 'false' || scenario == 'null';
      expect(reads, hasLength(scenario == 'account-changed' ? 0 : 1));
      for (final read in reads) {
        expect(read.queryParameters, isNot(contains('assetType')));
        expect(read.queryParameters['symbol'], 'aapl_usdt');
      }
      expect(writes, hasLength(submitted ? 1 : 0));
      if (submitted) {
        expect(writes.single.path, endsWith('/order/follow-up'));
        expect(writes.single.queryParameters['orderId'], 123);
        expect(writes.single.queryParameters['origQty'], '1000');
      }
      final message = submitted ? strings.jc_operation_successful
          : strings.futures_order_write_target_changed;
      expect(find.text(message), findsOneWidget);
      if (!submitted) expect(find.text(strings.jc_operation_successful), findsNothing);
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
