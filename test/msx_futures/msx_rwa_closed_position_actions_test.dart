import 'package:dio/dio.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_home_futures/msx_futures_position_page.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_position_title_view.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_reveres_dialog.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_rwa/msx_rwa_futures_close_policy.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

MSXFuturesSymbolModel symbol(int id) => MSXFuturesSymbolModel.fromMap({
      'id': id,
      'symbol': 'spcx_usdt',
      'baseCoin': 'spcx',
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractType': 'PERPETUAL',
      'contractSize': '1',
      'minQty': '1',
      'pricePrecision': 2,
      'minStepPrice': '0.01',
    });

MSXRwaSpotSession session(int id, String state) => MSXRwaSpotSession(
      symbolId: id,
      state: state,
      canPlaceOrder: state != 'CLOSED' && state != 'HALTED',
      serverTime: DateTime.utc(2026, 10, 21),
      receivedAtMillis: DateTime.now().millisecondsSinceEpoch,
      sessions: const [],
    );

void main() {
  const rwa = MSXKlineMarketType.rwaFutures;
  group('RWA position action session policy', () {
    for (final state in [
      'CLOSED',
      'HALTED',
      'REGULAR',
      'PRE_MARKET',
      'POST_MARKET'
    ]) {
      test('uses authoritative contract session $state', () async {
        final policy =
            MSXRwaFuturesClosePolicy(loader: (id) async => session(id, state));
        expect(await policy.requiresLimitPrice(rwa, [symbol(104)]),
            state == 'CLOSED' || state == 'HALTED');
      });
    }
    test('ordinary and demo futures do not request RWA sessions', () async {
      final policy = MSXRwaFuturesClosePolicy(
          loader: (_) async => throw StateError('must not request RWA'));
      for (final market in [
        MSXKlineMarketType.uType,
        MSXKlineMarketType.cType,
        MSXKlineMarketType.simUType,
        MSXKlineMarketType.simCType
      ]) {
        expect(await policy.requiresLimitPrice(market, [symbol(0)]), isFalse);
      }
    });
    test('all-close checks each affected symbol and deduplicates positions',
        () async {
      final calls = <int>[];
      final policy = MSXRwaFuturesClosePolicy(loader: (id) async {
        calls.add(id);
        return session(id, id == 104 ? 'CLOSED' : 'REGULAR');
      });
      expect(
          await policy
              .requiresLimitPrice(rwa, [symbol(103), symbol(104), symbol(104)]),
          isTrue);
      expect(calls, [103, 104]);
      expect(await policy.requiresLimitPrice(rwa, []), isFalse);
    });
    test('rechecks before submission instead of reusing an open result',
        () async {
      var state = 'REGULAR';
      final policy =
          MSXRwaFuturesClosePolicy(loader: (id) async => session(id, state));
      expect(await policy.requiresLimitPrice(rwa, [symbol(104)]), isFalse);
      state = 'CLOSED';
      expect(await policy.requiresLimitPrice(rwa, [symbol(104)]), isTrue);
    });
    test(
        'invalid id, missing session, mismatched symbol and request failure reject',
        () async {
      await expectLater(
          MSXRwaFuturesClosePolicy(loader: (id) async => session(id, 'REGULAR'))
              .requiresLimitPrice(rwa, [symbol(0)]),
          throwsStateError);
      for (final loader in <MSXRwaFuturesSessionLoader>[
        (_) async => null,
        (_) async => session(999, 'REGULAR'),
        (id) async => session(id, 'UNKNOWN'),
        (_) async => throw StateError('offline'),
      ]) {
        await expectLater(
            MSXRwaFuturesClosePolicy(loader: loader)
                .requiresLimitPrice(rwa, [symbol(104)]),
            throwsStateError);
      }
    });
  });

  setUp(() async => Lokalise.initMock());

  Future<ProviderContainer> mount(
      WidgetTester tester, MSXKlineMarketType market, Widget child,
      {MSXUnitType unit = MSXUnitType.cont,
      MSXFuturesSymbolModel? config,
      MSXFuturesSymbolModel? otherConfig,
      MSXRwaFuturesClosePolicy? sessionPolicy,
      String? latestPrice,
      MSXStopPLType stopType = MSXStopPLType.updown,
      List<MSXFuturesPositionModel> positions = const [],
      bool sliver = false,
      bool pushedPage = false,
      bool loading = false,
      bool showToasts = false}) async {
    if (loading) {
      final tracker = MSXUserBehaviorTracker();
      tracker.setQueueWriteHook((_) async => throw StateError('fixture storage'));
      addTearDown(() => tracker.setQueueWriteHook(null));
    }
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(overrides: [
      rwaFuturesActionSessionPolicyProvider.overrideWithValue(
        sessionPolicy ?? MSXRwaFuturesClosePolicy(loader: (id) async => session(id, 'REGULAR')),
      ),
      stopPLTypeProvider.overrideWith((ref) => stopType),
      for (final tab in [
        MSXFuturesStopPLSettingsTabType.fixed,
        MSXFuturesStopPLSettingsTabType.all,
        MSXFuturesStopPLSettingsTabType.order,
      ])
        stopPLProvider(coinType: market, stopPLType: tab)
            .overrideWith((ref) => MSXFuturesStopPLState(
                  isHighSettings: true,
                  priceType: MSXJCCoinSelectedPrice.NEW,
                  isEnableP: true,
                  isEnableL: true,
                  isBuyLong: true,
                  isProfitDelegateMarket: true,
                  isLossDelegateMarket: true,
                  pTriggerNormalPrice: '',
                  lTriggerNormalPrice: '',
                  pTriggerPrice: '',
                  pDelegatePrice: '',
                  lTriggerPrice: '',
                  lDelegatePrice: '',
                  amounts: '1',
                )),
    ]);
    addTearDown(container.dispose);
    container.read(futuresStateProvider(type: market).notifier)
      ..updateAllSymbolList([config ?? symbol(104)])
      ..updateSymbol(config ?? symbol(104))
      ..updateUnitType(unit)
      ..updateAllPositionList(positions);
    if (otherConfig != null) {
      final other = market == rwa ? MSXKlineMarketType.uType : rwa;
      container.read(futuresStateProvider(type: other).notifier)
        ..updateAllSymbolList([otherConfig])
        ..updateSymbol(otherConfig);
    }
    if (latestPrice != null) {
      container.read(futuresStateProvider(type: market).notifier).updateTicker(
            MSXFuturesTickertModel.fromMap({
              's': (config ?? symbol(104)).symbol,
              'c': latestPrice,
            }),
          );
    }
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          navigatorKey: showToasts ? Global.navigatorKey : null,
          builder: loading ? EasyLoading.init() : null,
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          initialRoute: pushedPage ? '/positions' : '/',
          home: pushedPage ? const Scaffold() : null,
          routes: {
            (pushedPage ? '/positions' : '/'): (_) => Scaffold(
              body: Consumer(builder: (context, ref, _) {
                kGlobalRef = ref;
                return sliver
                    ? CustomScrollView(slivers: [child])
                    : SingleChildScrollView(child: child);
              }),
            ),
          },
        ),
      ),
    ));
    if (loading) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
    return container;
  }

  final position = MSXFuturesPositionModel.fromMap({
    'symbol': 'spcx_usdt',
    'positionSide': 'LONG',
    'positionSize': '5',
    'availableCloseSize': '5',
    'entryPrice': '100',
    'leverage': 10,
  });

  // 真实表单同时覆盖普通 U 本位与 RWA：缺价不显示假百分比，原始面值不经 double。
  for (final market in [rwa, MSXKlineMarketType.uType]) {
    testWidgets('${market.name} 缺少参考价时不回填假百分比且禁止确认', (tester) async {
      final pendingPosition = MSXFuturesPositionModel.fromMap({
        'symbol': 'spcx_usdt', 'positionSide': 'LONG', 'positionSize': '5',
        'origQty': '5', 'entryPrice': '0', 'leverage': 10,
      });
      var enabled = true;
      await mount(tester, market, MSXFuturesStopPLSettingsFormWidget(
        coinType: market, tabType: MSXFuturesStopPLSettingsTabType.fixed,
        isUpdate: true, positionM: pendingPosition,
        isEnableConfirmBlock: (value) => enabled = value,
      ));
      await tester.enterText(find.byType(TextField).first, '350');
      await tester.pump();
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[1].controller!.text, isEmpty);
      expect(enabled, isFalse);
      // 通过真实弹窗确认事件验证未就绪拦截仍给出焦点反馈。
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      eventBus.fire(MSXFuturesStopPLConfirmEvent());
      await tester.pump();
      expect(fields.first.focusNode!.hasFocus, isTrue);
      pendingPosition.entryPrice = '100';
      await tester.enterText(find.byType(TextField).first, '110');
      await tester.pump();
      expect(fields[1].controller!.text, '10.00');
      expect(enabled, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    // 反算条件缺失时，止盈和止损都应回到用户编辑的比例输入，而非静默忽略。
    for (final profit in [true, false]) {
      testWidgets('${market.name} 未知反算价确认后聚焦比例输入 profit=$profit', (tester) async {
        final pending = MSXFuturesPositionModel.fromMap({
          'symbol': 'spcx_usdt', 'positionSide': 'LONG', 'positionSize': '5',
          'origQty': '5', 'entryPrice': '0', 'leverage': 10,
        });
        await mount(tester, market, MSXFuturesStopPLSettingsFormWidget(
          coinType: market, tabType: MSXFuturesStopPLSettingsTabType.fixed,
          isUpdate: true, positionM: pending,
        ));
        final index = profit ? 1 : 3;
        await tester.enterText(find.byType(TextField).at(index), '58');
        await tester.pump();
        final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(fields[index - 1].controller!.text, isEmpty);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        eventBus.fire(MSXFuturesStopPLConfirmEvent());
        await tester.pump();
        expect(fields[index].focusNode!.hasFocus, isTrue);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('${market.name} 止盈止损按原始高精度面值计算盈亏', (tester) async {
      const face = '1.234567890123456789';
      final config = MSXFuturesSymbolModel.fromMap({
        'symbol': 'spcx_usdt', 'baseCoin': 'spcx', 'quoteCoin': 'usdt',
        'underlyingType': 'U_BASED', 'contractType': 'PERPETUAL',
        'contractSize': face, 'minQty': '1', 'pricePrecision': 2,
        'minStepPrice': '0.01',
      });
      final restored = MSXFuturesPositionModel.fromMap({
        'symbol': 'spcx_usdt', 'positionSide': 'LONG', 'positionSize': '1000000000000000000',
        'origQty': '1000000000000000000', 'entryPrice': '100', 'leverage': 20,
      });
      await mount(tester, market, MSXFuturesStopPLSettingsFormWidget(
        coinType: market, tabType: MSXFuturesStopPLSettingsTabType.fixed,
        isUpdate: true, positionM: restored,
      ), config: config, stopType: MSXStopPLType.pnl);
      await tester.enterText(find.byType(TextField).first, '101');
      await tester.pump();
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(Decimal.parse(fields[1].controller!.text),
          Decimal.parse('1234567890123456789'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  // 实际弹窗与请求序列化一起验证，拦截 HTTP 请求以避免真实下单。
  for (final market in [MSXKlineMarketType.uType, rwa]) {
    for (final scenario in [
      const _CloseQuantityCase(MSXUnitType.cont, '350', '1000', '1000'),
      const _CloseQuantityCase(MSXUnitType.amount, null, '1', '1000'),
      const _CloseQuantityCase(MSXUnitType.nominalValue, '350', '350', '1000'),
      const _CloseQuantityCase(MSXUnitType.costValue, '350', '17.5', '1000'),
      const _CloseQuantityCase(MSXUnitType.costValue, '350', '17.5', '500',
          entered: '8.75'),
      const _CloseQuantityCase(MSXUnitType.costValue, null, '', '800',
          frozen: '200'),
      const _CloseQuantityCase(MSXUnitType.costValue, '350', '14', '800',
          frozen: '200', entered: '100'),
      const _CloseQuantityCase(MSXUnitType.amount, '350', '1', '500',
          entered: '0.5', switchToCostValue: true),
    ]) {
      testWidgets(
          '${market.name} 平仓 ${scenario.unit.name} 行情 ${scenario.price} '
          '手动数量 ${scenario.entered} 冻结 ${scenario.frozen}', (tester) async {
        final dio = Dio();
        addTearDown(dio.close);
        final requests = <Object?>[];
        dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options.data['origQty']);
          handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: {'rc': 0, 'result': true},
          ));
        }));
        final config = MSXFuturesSymbolModel.fromMap({
          ...symbol(104).toMap(),
          'contractSize': '0.001',
          'contractSizeString': '0.001',
          'quoteCoinDisplayPrecision': 2,
        });
        final snapshot = {
          'symbol': config.symbol,
          'positionSide': 'LONG',
          'positionSize': '1000',
          'closeOrderSize': scenario.frozen,
          'entryPrice': '100',
          'leverage': 20,
        };
        // HTTP 和 WS 持仓都保留原始张数；价值单位验证同一提交契约。
        final closePosition = scenario.unit == MSXUnitType.nominalValue
            ? MSXFuturesPositionModel.fromPosition(
                MSXFuturesPosition.fromJson(snapshot))
            : parseFuturesPositionSnapshot([snapshot]).single;
        final container = await mount(
          tester,
          market,
          MSXJCFuturesClosePopWidget(
            coinType: market,
            positionModel: closePosition,
            closePositionCallback: () {},
            dealPosition: () {},
            repository: MSXFuturesRepository(
              type: market,
              orderWebSocketStatus: () => 'fixture',
              positionOrderRequest:
                  MSXRequest.forTesting(dio, host: 'fixture.invalid'),
            ),
          ),
          unit: scenario.unit,
          config: config,
          latestPrice: scenario.price,
          loading: true,
        );
        await tester.pumpAndSettle();
        final quantity = find.byType(TextField).last;
        String inputText() =>
            tester.widget<TextField>(quantity).controller!.text;
        expect(inputText(), scenario.display);
        if (scenario.unit == MSXUnitType.nominalValue) {
          // 模拟停留在弹窗期间行情上涨，100% 仍应提交相同张数。
          container.read(futuresStateProvider(type: market).notifier).updateTicker(
                MSXFuturesTickertModel.fromMap({'s': config.symbol, 'c': '700'}),
              );
          await tester.pumpAndSettle();
        }
        final entered = scenario.entered;
        if (entered != null) {
          await tester.enterText(quantity, entered);
          await tester.pumpAndSettle();
        }
        if (scenario.switchToCostValue) {
          container.read(futuresStateProvider(type: market).notifier)
              .updateUnitType(MSXUnitType.costValue);
          await tester.pumpAndSettle();
          expect(inputText(), '8.75');
        }
        final context = tester.element(find.byType(MSXJCFuturesClosePopWidget));
        final confirm = find.text(Lt.of(context).confirm);
        await tester.ensureVisible(confirm);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(requests, [scenario.expected]);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  // 挂载真实平仓弹窗，验证默认限价和点击锁定，普通合约保持市价且可以切换。
  for (final market in [rwa, MSXKlineMarketType.uType]) {
    testWidgets('close dialog price lock for ${market.name}', (tester) async {
      await mount(
          tester,
          market,
          MSXJCFuturesClosePopWidget(
            coinType: market,
            positionModel: position,
            closePositionCallback: () {},
            dealPosition: () {},
            limitOnly: true,
          ));
      final context = tester.element(find.byType(MSXJCFuturesClosePopWidget));
      final l10n = Lt.of(context);
      final initiallyMarket = market != rwa;
      final selected =
          find.text(initiallyMarket ? l10n.market_price : l10n.jc_limit_price);
      expect(selected, findsWidgets);
      await tester.tap(selected.last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.jc_limit_price), findsWidgets);
      if (market == rwa) expect(find.text(l10n.market_price), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final market in [MSXKlineMarketType.uType, rwa]) {
    testWidgets('${market.name} 平仓弹窗连点只发送一次', (tester) async {
      final dio = Dio();
      addTearDown(dio.close);
      final requests = <RequestInterceptorHandler>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        expect(options.uri.path, endsWith('/order/create'));
        expect(options.data['origQty'], '5');
        requests.add(handler);
      }));
      await mount(tester, market, MSXJCFuturesClosePopWidget(
        coinType: market,
        positionModel: position,
        closePositionCallback: () {},
        dealPosition: () {},
        repository: MSXFuturesRepository(
          type: market,
          orderWebSocketStatus: () => 'fixture',
          positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
        ),
      ), loading: true);

      final label = Lt.of(tester.element(find.byType(MSXJCFuturesClosePopWidget))).confirm;
      await tester.enterText(find.byType(TextField).last, '5');
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.tap(find.text(label));
      await tester.pump(const Duration(seconds: 1));
      expect(requests, hasLength(1));
      expect(EasyLoading.isShow, isTrue);
      // 直接调用实际按钮回调，避免测试把 loading 遮罩误认为提交锁。
      final button = tester.widget<InkWell>(find.ancestor(
        of: find.text(label), matching: find.byType(InkWell)).first);
      button.onTap!.call();
      await tester.pump();
      expect(requests, hasLength(1));
      requests.single.resolve(Response(
        requestOptions: RequestOptions(path: '/order/create'),
        statusCode: 200,
        data: {'rc': 0, 'result': true},
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} 反手二次确认显示请求采用的整仓张数和杠杆',
        (tester) async {
      final previous = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
      addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
      final withPendingClose = MSXFuturesPositionModel.fromMap({
        ...position.toMap(),
        'positionSize': '1000',
        'closeOrderSize': '200',
        'leverage': 20,
      });
      await mount(
        tester,
        market,
        MSXJCFuturesReveresSecondDialog(
          coinType: market,
          showReveresDialogType: MSXJCShowReveresDialogType.all,
          positionModel: withPendingClose,
        ),
        unit: MSXUnitType.costValue,
        latestPrice: '350',
        config: MSXFuturesSymbolModel.fromMap({
          ...symbol(104).toMap(),
          'contractSize': '0.001',
          'contractSizeString': '0.001',
          'quoteCoinDisplayPrecision': 2,
        }),
      );
      expect(find.text('17.50 USDT'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} 反手和全平在途时拦截重复持仓操作', (tester) async {
      final previous = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
      addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
      final dio = Dio();
      addTearDown(dio.close);
      final paths = <String>[];
      final quantities = <Object?>[];
      final closeScopes = <Object?>[];
      final requests = <RequestInterceptorHandler>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        if (options.uri.path.endsWith('/order/create')) {
          quantities.add(options.data['origQty']);
        } else if (options.uri.path.endsWith('/position/close-all')) {
          closeScopes.add(options.queryParameters['assetType']);
        }
        paths.add(options.uri.path);
        requests.add(handler);
      }));
      final withPendingClose = MSXFuturesPositionModel.fromMap({
        ...position.toMap(), 'closeOrderSize': '2',
      });
      await mount(tester, market, MSXJCFuturesPositionPageWidget(
        coinType: market,
        symbolChangeCallBack: (_) {},
        closePositionCallback: (_, __) {},
        dealPosition: () {},
        repository: MSXFuturesRepository(
          type: market,
          orderWebSocketStatus: () => 'fixture',
          positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
        ),
      ), positions: [withPendingClose], sliver: true, loading: true);

      final row = tester.widget<MSXJCPositionListCell>(find.byType(MSXJCPositionListCell));
      final title = tester.widget<MSXJCPositionTitleView>(find.byType(MSXJCPositionTitleView));
      var reverseFinished = false;
      final first = row.backHandOrderBlock(withPendingClose).whenComplete(() {
        reverseFinished = true;
      });
      await row.backHandOrderBlock(withPendingClose);
      title.closeAllBlock();
      await tester.pump(const Duration(milliseconds: 10));
      expect(paths, [endsWith('/order/create')]);
      expect(quantities, ['5']);
      expect(EasyLoading.isShow, isTrue);
      requests[0].resolve(Response(
        requestOptions: RequestOptions(path: '/order/create'),
        statusCode: 200,
        data: {'rc': 0, 'result': true},
      ));
      await tester.pumpAndSettle();
      expect(reverseFinished, isTrue);
      await first;

      title.closeAllBlock();
      title.closeAllBlock();
      await tester.pumpAndSettle();
      final l10n = Lt.of(tester.element(find.byType(MSXJCPositionTitleView)));
      expect(find.textContaining(l10n.are_you_sure_close_all_position), findsOneWidget);
      await tester.tap(find.text(l10n.jc_sure));
      await tester.pump();
      title.closeAllBlock();
      await row.backHandOrderBlock(withPendingClose);
      await tester.pump(const Duration(milliseconds: 10));
      expect(paths, [endsWith('/order/create'), endsWith('/position/close-all')]);
      expect(closeScopes, [null]);
      expect(EasyLoading.isShow, isTrue);
      requests[1].resolve(Response(
        requestOptions: RequestOptions(path: '/position/close-all'),
        statusCode: 200,
        data: {'rc': 0, 'result': true},
      ));
      await tester.pumpAndSettle();
      expect(EasyLoading.isShow, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final response in <Map<String, Object?>>[
    {'rc': 0, 'result': false},
    {'code': 200, 'data': null},
    {'rc': 1, 'mc': 'ORDER_008', 'ma': <String>[]},
  ]) {
    testWidgets('全平按业务码处理 $response 并刷新持仓', (tester) async {
      final previous = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
      addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
      const market = MSXKlineMarketType.uType;
      final dio = Dio();
      addTearDown(dio.close);
      final paths = <String>[];
      var refreshes = 0;
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        paths.add(options.path);
        handler.resolve(Response(requestOptions: options, statusCode: 200,
            data: response));
      }));
      final position = MSXFuturesPositionModel.fromMap({
        'assetType': 0, 'symbol': 'spcx_usdt', 'positionSide': 'LONG',
        'positionSize': '5', 'entryPrice': '100', 'leverage': 10,
        'contractType': 'PERPETUAL',
      });
      await mount(tester, market, MSXJCFuturesPositionPageWidget(
        coinType: market,
        symbolChangeCallBack: (_) {},
        closePositionCallback: (_, __) {},
        dealPosition: () => refreshes++,
        repository: MSXFuturesRepository(
          type: market,
          positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
        ),
      ), positions: [position], sliver: true, loading: true, showToasts: true);
      final title = find.byType(MSXJCPositionTitleView);
      final l10n = Lt.of(tester.element(title));
      tester.widget<MSXJCPositionTitleView>(title).closeAllBlock();
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.jc_sure));
      await tester.pumpAndSettle();
      expect(paths, [endsWith('/position/close-all')]);
      expect(refreshes, 1);
      expect(find.text(l10n.jc_operation_successful),
          response['rc'] == 1 ? findsNothing : findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });
  }

  // 验证限价勾选和真实请求草稿同步，点击复选框不能恢复为 MARKET；全部仓位不受影响。
  testWidgets('体验金平仓只关闭确认弹窗，成功后保留持仓路由', (tester) async {
    final previous = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
    final dio = Dio();
    addTearDown(dio.close);
    RequestInterceptorHandler? pending;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.data['welfareClose'], 'true');
      pending = handler;
    }));
    final coupon = MSXFuturesPositionModel.fromMap({
      'symbol': 'spcx_usdt',
      'positionSide': 'LONG',
      'positionSize': '5',
      'entryPrice': '100',
      'leverage': 10,
      'welfareAccount': true,
    });
    var refreshes = 0;
    await mount(tester, MSXKlineMarketType.uType, MSXJCFuturesPositionPageWidget(
      coinType: MSXKlineMarketType.uType,
      symbolChangeCallBack: (_) {},
      closePositionCallback: (_, __) {},
      dealPosition: () => refreshes++,
      repository: MSXFuturesRepository(
        type: MSXKlineMarketType.uType,
        orderWebSocketStatus: () => 'fixture',
        positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
      ),
    ), positions: [coupon], sliver: true, pushedPage: true, loading: true);

    await tester.pumpAndSettle();
    final page = find.byType(MSXJCFuturesPositionPageWidget);
    final context = tester.element(page);
    final strings = Lt.of(context);
    expect(Navigator.of(context).canPop(), isTrue);
    await tester.tap(find.text(strings.futures_market_price_close_all));
    await tester.pumpAndSettle();
    expect(find.text(strings.jc_market_liq_tips), findsOneWidget);
    await tester.tap(find.text(strings.jc_sure));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(pending, isNotNull);
    expect(find.text(strings.jc_market_liq_tips), findsNothing);
    pending!.resolve(Response(
      requestOptions: RequestOptions(path: '/order/create'),
      statusCode: 200,
      data: {'rc': 0, 'result': true},
    ));
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
    expect(refreshes, 1);
    expect(Navigator.of(tester.element(page)).canPop(), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('RWA 止盈止损缺少换算价格时数量留空，不把未知回填为零', (tester) async {
    final pendingPosition = MSXFuturesPositionModel.fromMap({
      'symbol': 'spcx_usdt', 'positionSide': 'LONG', 'positionSize': '5',
      'origQty': '5', 'entryPrice': '0', 'leverage': 10,
    });
    var enabled = true;
    await mount(tester, rwa, MSXFuturesStopPLSettingsFormWidget(
      coinType: rwa, tabType: MSXFuturesStopPLSettingsTabType.fixed,
      isUpdate: true, positionM: pendingPosition,
      isEnableConfirmBlock: (value) => enabled = value,
    ), unit: MSXUnitType.costValue);
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.map((field) => field.controller!.text), everyElement(isEmpty));
    expect(enabled, isFalse);
    eventBus.fire(MSXFuturesStopPLConfirmEvent());
    await tester.pump();
    expect(fields.last.focusNode!.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  // 挂载真实回填表单，验证 58% 经价值单位回填后提交仍是 58 张，不能浮点截成 57。
  for (final market in [rwa, MSXKlineMarketType.uType]) {
    testWidgets('${market.name} 止盈止损价值回填保持精确的 58 张', (tester) async {
      final restored = MSXFuturesPositionModel.fromMap({
        'symbol': 'spcx_usdt', 'positionSide': 'LONG', 'positionSize': '100',
        'origQty': '58', 'entryPrice': '100', 'leverage': 10,
      });
      final key = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
      final container = await mount(tester, market,
          MSXFuturesStopPLSettingsFormWidget(
            key: key, coinType: market,
            tabType: MSXFuturesStopPLSettingsTabType.fixed,
            isUpdate: true, positionM: restored,
          ), unit: MSXUnitType.nominalValue);
      key.currentState!.syncQuantityInputToState();
      final provider = stopPLProvider(
          coinType: market, stopPLType: MSXFuturesStopPLSettingsTabType.fixed);
      expect(container.read(provider).amounts, '58');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final market in [rwa, MSXKlineMarketType.uType]) {
    for (final unit in MSXUnitType.values) {
      testWidgets('${market.name} 止盈止损 ${unit.name} 保留回填张数并换算手动数量',
          (tester) async {
        final restored = MSXFuturesPositionModel.fromMap({
          'symbol': 'spcx_usdt',
          'positionSide': 'LONG',
          'positionSize': '1000',
          'origQty': '100',
          'entryPrice': '350.01',
          'leverage': 20,
        });
        final config = MSXFuturesSymbolModel.fromMap({
          ...symbol(104).toMap(),
          'contractSize': '0.001',
          'contractSizeString': '0.001',
          'quoteCoinDisplayPrecision': 2,
        });
        final key = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
        const tab = MSXFuturesStopPLSettingsTabType.fixed;
        final container = await mount(
          tester,
          market,
          MSXFuturesStopPLSettingsFormWidget(
            key: key,
            coinType: market,
            tabType: tab,
            isUpdate: true,
            positionM: restored,
          ),
          unit: unit,
          config: config,
        );
        final provider = stopPLProvider(coinType: market, stopPLType: tab);
        key.currentState!.syncQuantityInputToState();
        expect(container.read(provider).amounts, '100');

        final entered = {
          MSXUnitType.cont: '200',
          MSXUnitType.amount: '0.2',
          MSXUnitType.nominalValue: '70.01',
          MSXUnitType.costValue: '3.51',
        };
        await tester.enterText(find.byType(TextField).last, entered[unit]!);
        await tester.pumpAndSettle();
        key.currentState!.syncQuantityInputToState();
        expect(container.read(provider).amounts, '200');
        container.read(futuresStateProvider(type: market).notifier).updateUnitType(
            unit == MSXUnitType.cont ? MSXUnitType.amount : MSXUnitType.cont);
        await tester.pumpAndSettle();
        final field = tester.widget<TextField>(find.byType(TextField).last);
        expect(field.controller!.text.decimal,
            (unit == MSXUnitType.cont ? '0.2' : '200').decimal);
        key.currentState!.syncQuantityInputToState();
        expect(container.read(provider).amounts, '200');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('order TPSL is locked to limit orders when the session is closed',
      (tester) async {
    final key = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
    final container = await mount(
        tester,
        rwa,
        MSXFuturesStopPLSettingsFormWidget(
          key: key,
          coinType: rwa,
          tabType: MSXFuturesStopPLSettingsTabType.order,
          forceLimitOnly: true,
        ));
    final provider = stopPLProvider(
        coinType: rwa, stopPLType: MSXFuturesStopPLSettingsTabType.order);
    expect(container.read(provider).isProfitDelegateMarket, isFalse);
    expect(container.read(provider).isLossDelegateMarket, isFalse);
    final label = Lt.of(tester.element(find.byKey(key))).limit_order;
    await tester.ensureVisible(find.text(label).first);
    await tester.tap(find.text(label).first);
    await tester.pump();
    expect(container.read(provider).isProfitDelegateMarket, isFalse);
    expect(container.read(provider).isLossDelegateMarket, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final tab in [
    MSXFuturesStopPLSettingsTabType.fixed,
    MSXFuturesStopPLSettingsTabType.all
  ]) {
    testWidgets('partial TPSL limit-only state for ${tab.name}',
        (tester) async {
      final container = await mount(
          tester,
          rwa,
          MSXFuturesStopPLSettingsFormWidget(
            coinType: rwa,
            tabType: tab,
            positionM: position,
            forceLimitOnly: true,
          ));
      final provider = stopPLProvider(coinType: rwa, stopPLType: tab);
      if (tab == MSXFuturesStopPLSettingsTabType.fixed) {
        expect(container.read(provider).isProfitDelegateMarket, isFalse);
        expect(container.read(provider).isLossDelegateMarket, isFalse);
        final text = Lt.of(
                tester.element(find.byType(MSXFuturesStopPLSettingsFormWidget)))
            .limit_order;
        expect(find.text(text), findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          await tester.ensureVisible(find.text(text).at(i));
          await tester.tap(find.text(text).at(i));
          await tester.pump();
        }
        final state = container.read(provider).copyWith(
              isEnableP: true,
              isEnableL: true,
              pTriggerPrice: '110',
              lTriggerPrice: '90',
              pDelegatePrice: '109',
              lDelegatePrice: '89',
            );
        expect(state.fixedTabParams['profitDelegateOrderType'], 'LIMIT');
        expect(state.fixedTabParams['stopDelegateOrderType'], 'LIMIT');
      } else {
        expect(container.read(provider).isProfitDelegateMarket, isTrue);
        expect(container.read(provider).isLossDelegateMarket, isTrue);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final market in [rwa, MSXKlineMarketType.uType]) {
    testWidgets(
        'open-session partial TPSL remains switchable for ${market.name}',
        (tester) async {
      final key = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
      final container = await mount(
          tester,
          market,
          MSXFuturesStopPLSettingsFormWidget(
            key: key,
            coinType: market,
            tabType: MSXFuturesStopPLSettingsTabType.fixed,
            positionM: position,
          ));
      final provider = stopPLProvider(
          coinType: market, stopPLType: MSXFuturesStopPLSettingsTabType.fixed);
      expect(container.read(provider).isProfitDelegateMarket, isTrue);
      final label = Lt.of(tester.element(find.byKey(key))).limit_order;
      await tester.ensureVisible(find.text(label).first);
      await tester.tap(find.text(label).first);
      await tester.pump();
      expect(container.read(provider).isProfitDelegateMarket, isFalse);
      await tester.tap(find.text(label).first);
      await tester.pump();
      expect(container.read(provider).isProfitDelegateMarket, isTrue);
      if (market == rwa) {
        // 模拟确认时检测到刚刚休市，强制同步限价后不能再取消。
        key.currentState!.requireLimitOrders();
        await tester.pump();
        await tester.tap(find.text(label).first);
        await tester.pump();
        expect(container.read(provider).isProfitDelegateMarket, isFalse);
        expect(container.read(provider).isLossDelegateMarket, isFalse);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('持仓行保证金率保留百分比进位边界', (tester) async {
    const market = MSXKlineMarketType.uType;
    final config = symbol(104);
    final row = MSXFuturesPositionModel.fromMap({
      'symbol': config.symbol,
      'assetType': 0,
      'positionSide': 'LONG',
      'positionType': 'ISOLATED',
      'positionSize': '10',
      'entryPrice': '100',
      'isolatedMargin': '99.99999999999999999999',
      'leverage': 10,
    });
    final container = await mount(tester, market, MSXJCFuturesPositionPageWidget(
      coinType: market,
      symbolChangeCallBack: (_) {},
      closePositionCallback: (_, __) {},
      dealPosition: () {},
    ), config: config, positions: [row], sliver: true);
    container.read(futuresStateProvider(type: market).notifier)
      ..updateAllLeverList([
        MSXFuturesLeverageResult(symbol: config.symbol, leverageBrackets: [
          MSXFuturesLeverageModel(maxLeverage: '100',
              maxNominalValue: '1000000', maintMarginRate: '0.005'),
        ]),
      ])
      ..updateMarkPrice(MSXFuturesPriceModel.fromMap({
        's': config.symbol, 'p': '100',
      }));
    await tester.pumpAndSettle();
    expect(find.text('5.01%'), findsOneWidget);
  });

  for (final scenario in [
    'mixed', 'filtered', 'filter-changed', 'opposite-added',
    'welfare-added', 'rwa-closed', 'rwa-reverse', 'same-symbol',
  ]) {
    testWidgets('统一持仓全平覆盖完整账户 $scenario', (tester) async {
      const ordinary = MSXKlineMarketType.uType;
      final stock = symbol(104);
      final normal = MSXFuturesSymbolModel.fromMap({
        if (scenario == 'same-symbol') ...stock.toMap() else ...symbol(20).toMap(),
        'symbol': scenario == 'same-symbol' ? stock.symbol : 'btc_usdt',
        'baseCoin': scenario == 'same-symbol' ? stock.baseCoin : 'btc',
        'id': 20,
      });
      final checks = <int>[];
      final requests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(requestOptions: options, statusCode: 200,
              data: {'rc': 0, 'result': true}));
        }));
      addTearDown(dio.close);
      final user = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
      addTearDown(() => MSXUserInfoCase().setUserInfoCase = user);
      final positions = [
        MSXFuturesPositionModel.fromMap({
          'symbol': normal.symbol, 'contractType': 'PERPETUAL', 'positionSize': '2', 'positionSide': 'LONG', 'assetType': 0,
        }),
        MSXFuturesPositionModel.fromMap({
          'symbol': stock.symbol, 'positionSize': '5', 'positionSide': 'SHORT', 'assetType': 1,
        }),
      ];
      final container = await mount(tester, ordinary, MSXJCFuturesPositionPageWidget(
        coinType: ordinary,
        symbolChangeCallBack: (_) {},
        closePositionCallback: (_, __) {},
        dealPosition: () {},
        repository: MSXFuturesRepository(type: ordinary,
            positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid')),
      ), config: normal, otherConfig: stock, positions: positions, sliver: true,
        loading: true, sessionPolicy: MSXRwaFuturesClosePolicy(loader: (id) async {
          checks.add(id);
          return session(id, scenario == 'rwa-closed' ? 'CLOSED' : 'REGULAR');
        }),
      );
      final rows = tester.widgetList<MSXJCPositionListCell>(
          find.byType(MSXJCPositionListCell));
      expect(rows.map((row) => row.coinType), [ordinary, rwa]);
      if (scenario != 'same-symbol') {
        expect(find.text('永续'), findsNWidgets(2));
        expect(find.textContaining('RWA 永续'), findsNothing);
      }
      if (scenario == 'rwa-reverse') {
        final submit = rows.last.backHandOrderBlock(positions.last);
        await tester.pumpAndSettle();
        await submit;
        expect(checks, [104]);
        final request = requests.single;
        expect(request.uri.path, '/ex/future-u/trade/order/create');
        expect(request.data['symbol'], stock.symbol);
        expect(request.data['positionSide'], 'SHORT');
        expect(request.data['origQty'], '5');
        expect(request.data.containsKey('assetType'), isFalse);
        await tester.pumpWidget(const SizedBox());
        return;
      }
      final title = find.byType(MSXJCPositionTitleView);
      final l10n = Lt.of(tester.element(title));
      final blockedNotice = find.text(l10n.futures_position_actions_unavailable);
      if (scenario == 'same-symbol') {
        expect(blockedNotice, findsNWidgets(2));
        final blockedRows = find.ancestor(
          of: find.byType(MSXJCPositionListCell),
          matching: find.byWidgetPredicate((widget) =>
              widget is IgnorePointer && widget.ignoring &&
              widget.child is MSXJCPositionListCell),
        );
        expect(blockedRows, findsNWidgets(2));
      } else {
        expect(blockedNotice, findsNothing);
      }
      if (scenario == 'filtered' || scenario == 'rwa-closed') {
        container.read(hideOtherSymbolProvider.notifier).state = true;
        await tester.pump();
        expect(find.byType(MSXJCPositionListCell), findsOneWidget);
      }
      await tester.tap(find.text(l10n.futures_close_contract_all));
      await tester.pumpAndSettle();
      final scopeText = '${l10n.personal_center_crypto_futures} / ${l10n.home_rwa_futures}';
      expect(find.text(l10n.are_you_sure_close_all_position), findsOneWidget);
      expect(find.textContaining(scopeText), findsNothing);
      if (scenario == 'filter-changed') {
        container.read(hideOtherSymbolProvider.notifier).state = true;
        await tester.pump();
      }
      if (scenario == 'opposite-added' || scenario == 'welfare-added') {
        container.read(futuresStateProvider(type: ordinary).notifier)
            .updateAllPositionList([
          ...positions,
          MSXFuturesPositionModel.fromMap({
            ...positions.last.toMap(),
            if (scenario == 'opposite-added') 'positionSide': 'LONG',
            if (scenario == 'welfare-added') 'welfareAccount': true,
          }),
        ]);
        await tester.pump();
      }
      await tester.tap(find.text(l10n.jc_sure));
      await tester.pumpAndSettle();
      final positionsChanged = ['opposite-added', 'welfare-added'].contains(scenario);
      if (positionsChanged) {
        expect(requests, isEmpty);
      } else {
        final request = requests.single;
        expect(request.uri.path, '/ex/future-u/trade/position/close-all');
        expect(request.queryParameters, isEmpty);
        expect(request.data, isNull);
      }
      expect(checks, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  test('reverse callbacks verify session before dialogs and requests', () {
    final page = File('lib/msx_home_futures/msx_futures_position_page.dart')
        .readAsStringSync();
    final cell = File(
            'lib/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart')
        .readAsStringSync();
    expect(
        page.substring(page.indexOf('Future<void> _createBackHandOrder'),
            page.indexOf('// 点击全部平仓')),
        contains('loadRwaFuturesLimitOnly'));
    expect(cell.substring(cell.indexOf('Future<void> showReveresDialog()')),
        contains('loadRwaFuturesLimitOnly'));
  });
}

class _CloseQuantityCase {
  const _CloseQuantityCase(this.unit, this.price, this.display, this.expected,
      {this.entered, this.frozen = '0', this.switchToCostValue = false});

  final MSXUnitType unit;
  final String? price;
  final String display;
  final String expected;
  final String? entered;
  final String frozen;
  final bool switchToCostValue;
}
