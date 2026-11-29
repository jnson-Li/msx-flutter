import 'package:dio/dio.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_dialogs/msx_futures_update_order_dialog.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'dart:async';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_modify_dialog.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import 'order_action_test_mmkv.dart';

void main() {
  late bool previousNetworkBlocked;
  setUp(() {
    Lokalise.initMock();
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-session');
    previousNetworkBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
  });
  tearDown(() {
    MSXEnvironmentSwitchGate.blocked = previousNetworkBlocked;
    MSXUserInfoCase().setUserInfoCase = null;
  });

  // 真实弹窗覆盖独立配置缓存缺失、行情推送、二次确认、延迟加载及失败重试。
  testWidgets('RWA 配置只在交易状态中也能正确回填，并响应 WS 行情', (tester) async {
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.amount, loadRepository: false);
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, '1.000');
    final contract = find.text('AAPLUSDT 永续');
    expect(contract, findsOneWidget);
    final strings = Lt.of(tester.element(contract));
    expect(tester.getTopLeft(find.text(strings.modify_order)).dx,
        tester.getTopLeft(contract).dx);
    expect(find.text('数量(AAPL)'), findsOneWidget);
    expect(find.text('-- USDT'), findsNWidgets(2));
    final notifier = kGlobalRef.read(futuresStateProvider(type: MSXKlineMarketType.rwaFutures).notifier);
    notifier.updateTicker(MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': '351.25'}));
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({'s': 'AAPL_USDT', 'p': '350.75'}));
    await tester.pump();
    expect(find.text('351.25 USDT'), findsOneWidget);
    expect(find.text('350.75 USDT'), findsOneWidget);
    notifier.updateTicker(MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': '352.25'}));
    await tester.pump();
    expect(find.text('352.25 USDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RWA 二次确认沿用交易状态配置，正确显示币对永续、数量和价格单位', (tester) async {
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.amount, loadRepository: false, confirmPage: true);
    expect(find.text('AAPLUSDT 永续'), findsOneWidget);
    expect(find.text('1 AAPL'), findsOneWidget);
    expect(find.text('350.00 USDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('配置延迟时等待加载，恢复后才回填数量；销毁后不更新页面', (tester) async {
    final delayed = Completer<void>();
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.amount, loadRepository: false, loadProvider: false,
        configDelay: delayed, settle: false);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    delayed.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, '1.000');
    expect(find.text('AAPLUSDT 永续'), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
    final disposed = Completer<void>();
    await tester.pumpWidget(const SizedBox());
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.amount, loadRepository: false, loadProvider: false,
        configDelay: disposed, settle: false);
    await tester.pumpWidget(const SizedBox());
    disposed.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('配置失败不展示假数量，重试成功后才允许改单', (tester) async {
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.amount, loadRepository: false, loadProvider: false,
        failFirstLoad: true);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(TextButton), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, '1.000');
    expect(_confirm(tester).enable, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RWA 小数张按面值回填，不能因数量精度不足显示为零', (tester) async {
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.amount, initialQuantity: '0.1', loadRepository: false);
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, '0.0001');
    expect(find.text('数量必须大于0'), findsNothing);
  });

  testWidgets('成本单位改价后按实际杠杆重算提交张数', (tester) async {
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.costValue, loadRepository: false);
    final quantity = tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text;
    expect(quantity.decimal, '17.5'.decimal);
    await tester.enterText(find.byType(TextField).at(0), '700');
    await tester.pump();
    expect(kGlobalRef.read(modifyOrderZhangProvider), Decimal.fromInt(500));
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, quantity);
    expect(_confirm(tester).enable, isTrue);
  });

  for (final market in [MSXKlineMarketType.uType, MSXKlineMarketType.rwaFutures]) {
    testWidgets('${market.name} 数量只聚焦再失焦后仍提交原始张数', (tester) async {
      final previousMmkv = MMKVPluginPlatform.instance;
      MMKVPluginPlatform.instance = OrderActionTestMmkv();
      addTearDown(() => MMKVPluginPlatform.instance = previousMmkv);
      await MSXMMKVUtil.initialize(rootDir: 'modify-order-quantity-fixture');
      final tracker = MSXUserBehaviorTracker();
      tracker.setQueueWriteHook((_) async => throw StateError('fixture storage'));
      addTearDown(() => tracker.setQueueWriteHook(null));
      final dio = Dio();
      addTearDown(dio.close);
      final submitted = <String>[];
      final reads = <RequestOptions>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        if (options.method == 'GET') {
          reads.add(options);
          handler.resolve(Response(requestOptions: options, statusCode: 200,
              data: {'rc': 0, 'result': {'items': [
                _liveOrder(market, quantity: '100'),
              ]}}));
          return;
        }
        submitted.add(options.uri.queryParameters['origQty']!);
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': true},
        ));
      }));
      final request = MSXRequest.forTesting(dio, host: 'fixture.invalid');
      await _pumpDialog(
        tester,
        market,
        unit: MSXUnitType.nominalValue,
        initialPrice: '350.01',
        initialQuantity: '100',
        repositoryFor: (type) => MSXFuturesRepository(
          type: type, positionOrderRequest: request,
        ),
        showLoading: true,
      );
      final quantity = find.byType(TextField).at(1);
      final controller = tester.widget<TextField>(quantity).controller!;
      expect(controller.text.decimal, Decimal.fromInt(35));
      await tester.tap(quantity);
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      kGlobalRef.read(futuresStateProvider(type: market).notifier)
          .updateUnitType(MSXUnitType.cont);
      await tester.pumpAndSettle();
      expect(controller.text, '100');
      _confirm(tester).onTap!();
      await tester.pumpAndSettle();
      expect(reads.single.queryParameters, isNot(contains('assetType')));
      expect(submitted, ['100']);
      expect(tester.takeException(), isNull);
    });
  }

  for (final scenario in ['true', 'false', 'null', 'filled', 'cancelled',
      'collision', 'wrong-market', 'wrong-symbol', 'missing-asset-type',
      'account-changed', 'target-next-page', 'repeated-page', 'read-failed']) {
    testWidgets('改单提交时核对实时委托并展示实际结果 $scenario', (tester) async {
      final previousMmkv = MMKVPluginPlatform.instance;
      MMKVPluginPlatform.instance = OrderActionTestMmkv(preference: scenario == 'account-changed');
      addTearDown(() => MMKVPluginPlatform.instance = previousMmkv);
      await MSXMMKVUtil.initialize(rootDir: 'modify-order-validation-fixture');
      final tracker = MSXUserBehaviorTracker();
      tracker.setQueueWriteHook((_) async => throw StateError('fixture storage'));
      addTearDown(() => tracker.setQueueWriteHook(null));
      const market = MSXKlineMarketType.rwaFutures;
      const ordinary = MSXKlineMarketType.uType;
      final dio = Dio();
      addTearDown(dio.close);
      final reads = <RequestOptions>[];
      final writes = <RequestOptions>[];
      final request = MSXRequest.forTesting(dio, host: 'fixture.invalid');
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        if (options.method == 'GET') {
          reads.add(options);
          final page = options.queryParameters['page'];
          if (scenario == 'read-failed') {
            handler.reject(DioException(
                requestOptions: options, type: DioExceptionType.connectionError));
            return;
          }
          final more = scenario == 'repeated-page' ||
              (scenario == 'target-next-page' && page == 1);
          final target = _liveOrder(scenario == 'wrong-market' ? ordinary : market,
              state: scenario == 'filled' ? 'FILLED'
                  : scenario == 'cancelled' ? 'CANCELED' : 'NEW');
          if (scenario == 'missing-asset-type') target.remove('assetType');
          if (scenario == 'wrong-symbol') target['symbol'] = 'other_usdt';
          final items = [
            if (more)
              {..._liveOrder(market), 'id': 2}
            else
              target,
            if (scenario == 'collision')
              {..._liveOrder(market), 'symbol': 'other_usdt'},
          ];
          handler.resolve(Response(requestOptions: options, statusCode: 200,
              data: {'rc': 0, 'result': {'items': items, 'hasNext': more}}));
          return;
        }
        writes.add(options);
        handler.resolve(Response(requestOptions: options, statusCode: 200,
            data: {'rc': 0, 'result': scenario == 'null' ? null
                : ['true', 'target-next-page', 'missing-asset-type'].contains(scenario)}));
      }));
      await _pumpDialog(tester, market, unit: MSXUnitType.cont,
          repositoryFor: (type) => MSXFuturesRepository(type: type, positionOrderRequest: request),
          showLoading: true, showToasts: true);
      final strings = Lt.of(tester.element(find.byType(MSXJCFuturesOrderModifyDialog)));
      _confirm(tester).onTap!();
      if (scenario == 'account-changed') {
        await tester.pumpAndSettle();
        expect(find.byType(MSXJCFuturesUpdateOrderConfirmDialog), findsOneWidget);
        MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'another-fixture-session');
        await tester.tap(find.text(strings.confirm).last);
      }
      await tester.pumpAndSettle();
      final submitted = ['true', 'target-next-page', 'missing-asset-type'].contains(scenario) ||
          scenario == 'false' || scenario == 'null';
      expect(reads.map((read) => read.queryParameters['page']),
          scenario == 'account-changed' ? isEmpty
              : ['target-next-page', 'repeated-page'].contains(scenario) ? [1, 2] : [1]);
      for (final read in reads) {
        expect(read.queryParameters, isNot(contains('assetType')));
        expect(read.queryParameters['symbol'], _liveOrder(market)['symbol']);
        expect(read.queryParameters['state'], 'UNFINISHED');
        expect(read.queryParameters['type'], 'ORDER');
      }
      expect(writes, hasLength(submitted ? 1 : 0));
      if (submitted) {
        expect(writes.single.path, endsWith('/order/update'));
        expect(writes.single.queryParameters['orderId'], 1);
      }
      final message = submitted ? strings.jc_operation_successful
          : strings.futures_order_write_target_changed;
      expect(find.text(message), findsOneWidget);
      if (!submitted) expect(find.text(strings.jc_operation_successful), findsNothing);
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('改单最小名义价值保留超出浮点有效位的门槛', (tester) async {
    final previousMmkv = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = OrderActionTestMmkv();
    addTearDown(() => MMKVPluginPlatform.instance = previousMmkv);
    await MSXMMKVUtil.initialize(rootDir: 'modify-order-quantity-fixture');
    final tracker = MSXUserBehaviorTracker();
    tracker.setQueueWriteHook((_) async => throw StateError('fixture storage'));
    addTearDown(() => tracker.setQueueWriteHook(null));
    final dio = Dio();
    addTearDown(dio.close);
    final submitted = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      submitted.add(options.uri.queryParameters['origQty']!);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {'rc': 0, 'result': true},
      ));
    }));

    // 100 张 × 0.001 × 350.01 = 35.001，略高的门槛必须拦截。
    const market = MSXKlineMarketType.uType;
    await _pumpDialog(tester, market,
        unit: MSXUnitType.cont,
        initialPrice: '350.01',
        initialQuantity: '100',
        minNotional: '35.001000000000000000000000001',
        orderRepository: MSXFuturesRepository(
          type: market,
          positionOrderRequest: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
        ));
    _confirm(tester).onTap!();
    await tester.pumpAndSettle();
    expect(submitted, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RWA 仅独立配置可用时也能按实际杠杆反算手动改单数量', (tester) async {
    await _pumpDialog(tester, MSXKlineMarketType.rwaFutures,
        unit: MSXUnitType.costValue, loadProvider: false);
    await tester.enterText(find.byType(TextField).at(1), '8.75');
    await tester.pump();
    expect(kGlobalRef.read(modifyOrderZhangProvider), Decimal.fromInt(500));
  });

  for (final market in [MSXKlineMarketType.uType, MSXKlineMarketType.rwaFutures]) {
    testWidgets('${market.name} 无有效止损反算价时禁止改单确认，恢复后允许确认', (tester) async {
      await _pumpDialog(tester, market, unit: MSXUnitType.cont, orderSide: 'BUY');
      expect(_confirm(tester).enable, isTrue);
      await tester.enterText(find.byType(TextField).at(5), '-100');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField).at(4)).controller!.text, isEmpty);
      expect(_confirm(tester).enable, isFalse);
      await tester.enterText(find.byType(TextField).at(5), '-10');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField).at(4)).controller!.text, '315.00');
      expect(_confirm(tester).enable, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  // 真实改单弹窗覆盖普通 U 本位、币本位与 RWA；内存配置和偏好替代外部服务。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    for (final unit in MSXUnitType.values) {
      testWidgets(
          '${market.name} ${unit.name} validates each input before submit',
          (tester) async {
        await _pumpDialog(tester, market, unit: unit);
        final price = find.byType(TextField).at(0);
        final quantity = find.byType(TextField).at(1);
        expect(_confirm(tester).enable, isTrue);
        if (!market.isCoinMode) {
          // 同一份 1000 张委托按 0.001 面值、350 价格和实际 20 倍杠杆回填。
          final expected = {
            MSXUnitType.cont: '1000',
            MSXUnitType.amount: '1',
            MSXUnitType.nominalValue: '350',
            MSXUnitType.costValue: '17.5',
          };
          expect(tester.widget<TextField>(quantity).controller?.text.decimal,
              expected[unit]!.decimal);
        }

        // 清空与零值立即显示相同提示，禁用确认；修正一个字段不能放行另一个。
        for (final value in ['', '0']) {
          await tester.enterText(price, value);
          await tester.enterText(quantity, value);
          await tester.pump();
          expect(find.text('价格必须大于0'), findsOneWidget);
          expect(find.text('数量必须大于0'), findsOneWidget);
          expect(_confirm(tester).enable, isFalse);
          _confirm(tester).onTap?.call();
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        await tester.enterText(price, '350');
        await tester.pump();
        expect(find.text('价格必须大于0'), findsNothing);
        expect(find.text('数量必须大于0'), findsOneWidget);
        expect(_confirm(tester).enable, isFalse);

        await tester.enterText(quantity, '1');
        await tester.pump();
        expect(find.text('数量必须大于0'), findsNothing);
        expect(_confirm(tester).enable, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        '${market.name} decimal zero and initial empty values stay invalid',
        (tester) async {
      await _pumpDialog(tester, market,
          unit: MSXUnitType.amount, initialPrice: '0', initialQuantity: '0');
      expect(find.text('价格必须大于0'), findsOneWidget);
      expect(find.text('数量必须大于0'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), '0.00');
      await tester.enterText(
          find.byType(TextField).at(1), market.isCoinMode ? '0' : '0.000');
      await tester.pump();
      expect(find.text('价格必须大于0'), findsOneWidget);
      expect(find.text('数量必须大于0'), findsOneWidget);
      expect(_confirm(tester).enable, isFalse);

      await tester.enterText(find.byType(TextField).at(0), '0.01');
      await tester.enterText(
          find.byType(TextField).at(1), market.isCoinMode ? '100' : '0.001');
      await tester.pump();
      expect(find.text('价格必须大于0'), findsNothing);
      expect(find.text('数量必须大于0'), findsNothing);
      expect(_confirm(tester).enable, isTrue);
    });
  }
}

MSXCommonButton _confirm(WidgetTester tester) =>
    tester.widget<MSXCommonButton>(find.byType(MSXCommonButton).last);

// 缺少实时行情时仍能校验张/币数量；使用非 1 面值和 20 倍杠杆回填已有委托。
Future<void> _pumpDialog(WidgetTester tester, MSXKlineMarketType market,
    {required MSXUnitType unit,
    MSXFuturesRepository? orderRepository,
    MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor,
    bool showLoading = false,
    bool showToasts = false,
    String initialPrice = '350',
    String minNotional = '0',
    String initialQuantity = '1000', String orderSide = 'SELL', bool loadRepository = true, bool loadProvider = true,
    Completer<void>? configDelay, bool settle = true, bool confirmPage = false, bool failFirstLoad = false}) async {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final symbol = MSXFuturesSymbolModel.fromMap({
    'symbol': 'aapl_usdt',
    'baseCoin': 'aapl',
    'quoteCoin': 'usdt',
    'underlyingType': market.isCoinMode ? 'C_BASED' : 'U_BASED',
    'contractType': 'PERPETUAL',
    'contractSize': market.isCoinMode ? '100' : '0.001',
    'minQty': '1',
    'minNotional': minNotional,
    'pricePrecision': 2,
    'minStepPrice': '0.01',
    'baseCoinDisplayPrecision': 8,
    'quoteCoinDisplayPrecision': 2,
  });
  var attempts = 0;
  final repository =
      MSXFuturesMarketDataRepository(loader: (_) async {
        if (configDelay != null) await configDelay.future;
        if (failFirstLoad && attempts++ == 0) throw StateError('fixture config unavailable');
        return [symbol];
      });
  if (loadRepository) await repository.load(market);
  final container = ProviderContainer(overrides: [
    stopPLProvider(coinType: market, stopPLType: MSXFuturesStopPLSettingsTabType.modifyOrder)
      .overrideWith((ref) => MSXFuturesStopPLState(isHighSettings: true,
        priceType: MSXJCCoinSelectedPrice.NEW, isEnableP: true, isEnableL: true,
        isBuyLong: true, isProfitDelegateMarket: true, isLossDelegateMarket: true,
        pTriggerNormalPrice: '', lTriggerNormalPrice: '', pTriggerPrice: '',
        pDelegatePrice: '', lTriggerPrice: '', lDelegatePrice: '', amounts: '1000')),
  ]);
  addTearDown(container.dispose);
  final notifier = container.read(futuresStateProvider(type: market).notifier);
  if (loadProvider) {
    notifier.updateAllSymbolList([symbol]);
    notifier.updateSymbol(symbol);
  }
  notifier.updateUnitType(unit);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        navigatorKey: showToasts ? Global.navigatorKey : null,
        builder: orderRepository != null || showLoading ? EasyLoading.init() : null,
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          if (confirmPage) {
            return MSXJCFuturesUpdateOrderConfirmDialog(coinType: market,
                orderModel: MSXFuturesOrderModel.fromMap({'id': 1, 'symbol': symbol.symbol,
                  'positionSide': 'LONG', 'orderSide': 'BUY', 'orderType': 'LIMIT',
                  'price': initialPrice, 'origQty': initialQuantity, 'leverage': 20}),
                updateOrderModel: MSXJCUpdateOrderModel(price: '350'.decimal,
                  triggerProfitPrice: null, profitDelegatePrice: null,
                  profitDelegateOrderType: null, profitDelegateTimeInForce: null,
                  triggerStopPrice: null, stopDelegatePrice: null,
                  stopDelegateOrderType: null, stopDelegateTimeInForce: null,
                  triggerPriceType: null, inputCount: '1'));
          }
          return MSXJCFuturesOrderModifyDialog(
            coinType: market,
            orderModel: MSXFuturesOrderModel.fromMap({
              'id': 1,
              'symbol': symbol.symbol,
              'positionSide': 'LONG',
              'orderSide': orderSide,
              'orderType': 'LIMIT',
              'price': initialPrice,
              'origQty': initialQuantity,
              'leverage': 20,
            }),
            reloadDataBlcok: null,
            marketDataRepository: repository,
            orderRepository: orderRepository,
            repositoryFor: repositoryFor,
            selectedPriceLoader: () => null,
          );
        })),
      ),
    ),
  ));
  if (settle) { await tester.pumpAndSettle(); } else { await tester.pump(); }
}

Map<String, Object> _liveOrder(MSXKlineMarketType market,
        {String state = 'NEW', String quantity = '1000'}) =>
    {
      'id': 1,
      'assetType': market.accountAssetType!,
      'symbol': 'aapl_usdt',
      'state': state,
      'executedQty': '0',
      'origQty': quantity,
    };
