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
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_rwa/msx_rwa_futures_close_policy.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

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
      MSXStopPLType stopType = MSXStopPLType.updown}) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(overrides: [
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
      ..updateUnitType(unit);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            return SingleChildScrollView(child: child);
          })),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return container;
  }

  final position = MSXFuturesPositionModel.fromMap({
    'symbol': 'spcx_usdt',
    'positionSide': 'LONG',
    'positionSize': '5',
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

  // 验证限价勾选和真实请求草稿同步，点击复选框不能恢复为 MARKET；全部仓位不受影响。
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

  test('all-close and reverse verify session before dialogs and requests', () {
    final page = File('lib/msx_home_futures/msx_futures_position_page.dart')
        .readAsStringSync();
    final cell = File(
            'lib/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart')
        .readAsStringSync();
    expect(page,
        contains('if (!await _allowsMarketCloseAll() || !mounted) return;'));
    expect(page, contains('symbols: _listData.map('));
    expect(
        page.substring(page.indexOf('void _createBackHandOrder'),
            page.indexOf('// 点击全部平仓')),
        contains('loadRwaFuturesLimitOnly'));
    expect(cell.substring(cell.indexOf('void showReveresDialog()')),
        contains('loadRwaFuturesLimitOnly'));
  });
}
