import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef, Global;
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';

class _Environment {
  _Environment(this.container, this.router, this.strings);
  final ProviderContainer container;
  final GoRouter router;
  final Lt strings;
}

void main() {
  const analytics = MethodChannel('sensors_analytics_flutter_plugin');
  setUp(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(analytics, (_) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(analytics, null);
  });

  // 真实弹窗保留选择、确认、异步刷新和关闭时序，仅替换 HTTP/原生埋点。
  Future<_Environment> mount(
    WidgetTester tester, {
    MSXKlineMarketType market = MSXKlineMarketType.uType,
    String support = 'CROSSED,ISOLATED',
    bool isCross = false,
    bool advanced = false,
    bool withToast = false,
    String maxLeverage = '20',
    MSXFuturesPositionModel? position,
    MSXKlineMarketType? snapshotMarket,
    required MarginTypeSubmit submit,
    Future<List<MSXFuturesPositionModel>> Function()? positions,
    Future<MSXJCLeverageMode?> Function()? mode,
    String? Function()? account,
  }) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      leverageAccountProvider
          .overrideWithValue(account ?? () => 'test-session'),
      marginTypeSubmitProvider.overrideWithValue(submit),
      marginTypePositionsLoaderProvider
          .overrideWithValue((_) => positions?.call() ?? Future.value([])),
      leverageLoaderProvider.overrideWithValue((_) =>
          mode?.call() ??
          Future.value(MSXJCLeverageMode.fromJson({
            'leverageMode': 2,
            'positionType': null,
          }))),
    ]);
    addTearDown(container.dispose);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'btc_usdt',
      'initLeverage': 10,
      'initPositionType': isCross ? 'CROSSED' : 'ISOLATED',
      'supportPositionType': support,
    });
    final notifier =
        container.read(futuresStateProvider(type: market).notifier);
    notifier.updateSymbol(symbol);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: symbol.symbol, leverageBrackets: [
        MSXFuturesLeverageModel(
            maxLeverage: maxLeverage,
            maxNominalValue: '9007199254740993.12345678',
            maintMarginRate: '0.01'),
      ]),
    ]);
    if (withToast) {
      final previousKey = Global.navigatorKey;
      Global.navigatorKey = GlobalKey<NavigatorState>();
      addTearDown(() => Global.navigatorKey = previousKey);
    }
    final router =
        GoRouter(navigatorKey: withToast ? Global.navigatorKey : null, routes: [
      GoRoute(path: '/', builder: (_, __) => const Scaffold()),
      GoRoute(
          path: '/dialog',
          builder: (_, __) => Scaffold(
                body: advanced
                    ? MSXFuturesAdjustLeverDialog(
                        coinType: market,
                        symbolM: symbol,
                        longShortType: MSXLongShortDirection.LONG,
                        positionM: position,
                        snapshotMarket: snapshotMarket,
                        isShowMarginType: true)
                    : MSXFuturesMarginTypeDialog(
                        coinType: market, symbolM: symbol, isCross: isCross),
              )),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return MaterialApp.router(
          routerConfig: router,
          builder: EasyLoading.init(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        );
      }),
    ));
    await tester.pumpAndSettle();
    router.push('/dialog');
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(
        advanced ? MSXFuturesAdjustLeverDialog : MSXFuturesMarginTypeDialog));
    return _Environment(container, router, Lt.of(context));
  }

  testWidgets('历史持仓杠杆高于新档位时，调整弹窗仍在轨道内绘制', (tester) async {
    final env = await mount(
      tester,
      market: MSXKlineMarketType.rwaFutures,
      advanced: true,
      maxLeverage: '5',
      position: MSXFuturesPositionModel.fromMap({
        'symbol': 'btc_usdt',
        'positionType': 'ISOLATED',
        'leverage': 20,
      }),
      submit: (_, __, ___, ____) async {},
    );
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '20');
    final track = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is MSXSliderPainter,
    );
    final rect = tester.getRect(track);
    expect(rect.right, lessThan(430));
    expect(tester.renderObject(track),
        paints..line(p1: const Offset(0, 1), p2: Offset(rect.width, 1)));
    env.router.pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final support in ['ISOLATED', '', 'NOT_CROSSED']) {
    testWidgets('$support 不支持全仓时禁止选择和提交该类型', (tester) async {
      final sent = <String>[];
      final env = await mount(tester,
          withToast: true,
          support: support,
          submit: (_, __, type, ___) async => sent.add(type));
      final context = tester.element(find.byType(MSXFuturesMarginTypeDialog));
      expect(
          tester
              .widget<Text>(find.text(env.strings.full_warehouse))
              .style
              ?.color,
          context.cvColors().textThird);
      await tester.tap(find.text(env.strings.full_warehouse));
      await tester.pump();
      final reason = support == 'ISOLATED'
          ? env.strings.futures_margin_type_unsupported
          : env.strings.futures_margin_type_config_unavailable;
      expect(find.text(reason), findsOneWidget);
      expect(sent, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text(env.strings.confirm));
      await tester.pumpAndSettle();
      if (support != 'ISOLATED') {
        expect(find.text(env.strings.futures_margin_type_config_unavailable),
            findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
      }
      expect(sent, support == 'ISOLATED' ? ['ISOLATED'] : isEmpty);
      expect(sent, isNot(contains('CROSSED')));
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('${market.name} ignores activity outside the target market and symbol',
        (tester) async {
      final sent = <String>[];
      final env = await mount(
        tester,
        market: market,
        withToast: true,
        submit: (_, __, type, ___) async => sent.add(type),
      );
      final targetAssetType = market.accountAssetType!;
      final notifier =
          env.container.read(futuresStateProvider(type: market).notifier);
      notifier.updateAllPositionList([
        MSXFuturesPositionModel.fromMap({
          'symbol': 'btc_usdt',
          'assetType': 1 - targetAssetType,
          'positionSide': 'LONG',
          'positionSize': '1',
        }),
        MSXFuturesPositionModel.fromMap({
          'symbol': 'eth_usdt',
          'assetType': targetAssetType,
          'positionSide': 'LONG',
          'positionSize': '1',
        }),
      ]);
      notifier.updateAllLimitMarketEntrustList([
        MSXFuturesOrderModel.fromMap({
          'symbol': 'btc_usdt',
          'assetType': 1 - targetAssetType,
          'positionSide': 'SHORT',
          'state': 'NEW',
        }),
      ]);
      await tester.pump();

      await tester.tap(find.text(env.strings.full_warehouse));
      await tester.tap(find.text(env.strings.confirm));
      await tester.pumpAndSettle();

      expect(sent, ['CROSSED']);
      expect(find.byType(MSXFuturesMarginTypeDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${market.name} 成功后刷新完成再关闭，空仓且模式为空仍同步配置', (tester) async {
      final response = Completer<List<MSXFuturesPositionModel>>();
      final calls = <String>[];
      final env = await mount(
        tester,
        market: market,
        submit: (m, symbol, type, all) async {
          expect(m, market);
          expect(symbol, 'btc_usdt');
          expect(all, isFalse);
          calls.add(type);
        },
        positions: () {
          calls.add('positions');
          return response.future;
        },
        mode: () async {
          calls.add('mode');
          return MSXJCLeverageMode.fromJson({'leverageMode': 2});
        },
      );
      await tester.tap(find.text(env.strings.full_warehouse));
      await tester.tap(find.text(env.strings.confirm));
      await tester.pump(const Duration(milliseconds: 400));
      expect(calls, ['CROSSED', 'positions', 'mode']);
      expect(find.byType(MSXFuturesMarginTypeDialog), findsOneWidget);
      response.complete([]);
      await tester.pumpAndSettle();
      final state = env.container.read(futuresStateProvider(type: market));
      expect(state.allPositionList, isEmpty);
      expect(state.symbolM.initPositionType, 'CROSSED');
      expect(state.allSymbolList.single.initPositionType, 'CROSSED');
      expect(state.getLeverType(MSXLongShortDirection.LONG),
          MSXLeverageType.CROSS);
      expect(find.byType(MSXFuturesMarginTypeDialog), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('保证金模式确认时拦截刚出现的同币对空头持仓', (tester) async {
    final sent = <String>[];
    final env = await mount(
      tester,
      market: MSXKlineMarketType.rwaFutures,
      withToast: true,
      submit: (_, __, type, ___) async => sent.add(type),
    );
    await tester.tap(find.text(env.strings.full_warehouse));
    env.container
        .read(futuresStateProvider(type: MSXKlineMarketType.rwaFutures).notifier)
        .updateAllPositionList([
      MSXFuturesPositionModel.fromMap({
        'symbol': 'BTC_USDT',
        'positionSide': 'SHORT',
        'positionSize': '1',
      }),
    ]);

    await tester.tap(find.text(env.strings.confirm));
    await tester.pump();

    expect(sent, isEmpty);
    expect(find.text(env.strings.futures_cannot_modify_ptype), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('分方向杠杆弹窗只用同方向委托拦截保证金模式变更', (tester) async {
    final env = await mount(
      tester,
      market: MSXKlineMarketType.rwaFutures,
      advanced: true,
      snapshotMarket: MSXKlineMarketType.uType,
      withToast: true,
      submit: (_, __, ___, ____) async {},
    );
    final notifier = env.container
        .read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier);
    MSXFuturesOrderModel order(String side) => MSXFuturesOrderModel.fromMap({
          'symbol': 'btc_usdt',
          'assetType': 1,
          'positionSide': side,
          'state': 'NEW',
        });
    notifier.updateAllLimitMarketEntrustList([order('SHORT')]);
    await tester.tap(find.text(env.strings.full_warehouse));
    await tester.pump();
    expect(find.text(env.strings.futures_cannot_modify_ptype), findsNothing);

    notifier.updateAllLimitMarketEntrustList([order('LONG')]);
    await tester.tap(find.text(env.strings.confirm));
    await tester.pump();
    expect(find.text(env.strings.futures_cannot_modify_ptype), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('全仓可反向切为逐仓，全部币对设置随提交传递', (tester) async {
    final env = await mount(
      tester,
      isCross: true,
      submit: (_, __, type, all) async {
        expect(type, 'ISOLATED');
        expect(all, isTrue);
      },
    );
    await tester.tap(find.text(env.strings.futures_isolated));
    await tester.tap(find.text(env.strings.futures_margin_type_adjust_all));
    await tester.tap(find.text(env.strings.confirm));
    await tester.pumpAndSettle();
    expect(
        env.container
            .read(futuresStateProvider(type: MSXKlineMarketType.uType))
            .symbolM
            .initPositionType,
        'ISOLATED');
    expect(find.byType(MSXFuturesMarginTypeDialog), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('高级模式杠杆弹窗同样禁用不支持的全仓选项', (tester) async {
    final env = await mount(
      tester,
      advanced: true,
      withToast: true,
      support: 'ISOLATED',
      submit: (_, __, ___, ____) async => fail('不得提交保证金模式'),
    );
    final cross = find
        .ancestor(
            of: find.text(env.strings.full_warehouse),
            matching: find.byType(InkWell))
        .first;
    expect(tester.widget<InkWell>(cross).onTap, isNotNull);
    // 同一弹窗的大额风险限额必须保留接口小数，不能经浮点数丢失个位和尾数。
    expect(
        find.textContaining('9,007,199,254,740,993.12345678'), findsOneWidget);
    await tester.tap(find.text(env.strings.full_warehouse));
    await tester.pump();
    expect(
        find.text(env.strings.futures_margin_type_unsupported), findsOneWidget);
    expect(tester.widget<InkWell>(cross).onTap, isNotNull);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  // 两个入口均验证反方向的禁用提示；提示不允许改变选择或触发请求。
  for (final advanced in [false, true]) {
    testWidgets('高级=$advanced 不支持逐仓时灰色且点击说明原因', (tester) async {
      var requests = 0;
      final env = await mount(tester,
          support: 'CROSSED',
          isCross: true,
          advanced: advanced,
          withToast: true, submit: (_, __, ___, ____) async {
        requests++;
      });
      final context = tester.element(find.byType(
          advanced ? MSXFuturesAdjustLeverDialog : MSXFuturesMarginTypeDialog));
      expect(
          tester
              .widget<Text>(find.text(env.strings.futures_isolated))
              .style
              ?.color,
          context.cvColors().textThird);
      await tester.tap(find.text(env.strings.futures_isolated));
      await tester.pump();
      expect(find.text(env.strings.futures_margin_type_unsupported),
          findsOneWidget);
      expect(requests, 0);
      expect(
          env.container
              .read(futuresStateProvider(type: MSXKlineMarketType.uType))
              .symbolM
              .initPositionType,
          'CROSSED');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final support in ['', 'UNKNOWN']) {
    testWidgets('高级模式配置=$support 时提示刷新重试', (tester) async {
      final env = await mount(tester,
          advanced: true,
          withToast: true,
          support: support,
          submit: (_, __, ___, ____) async => fail('不应提交'));
      await tester.tap(find.text(env.strings.full_warehouse));
      await tester.pump();
      expect(find.text(env.strings.futures_margin_type_config_unavailable),
          findsOneWidget);
      expect(
          env.container
              .read(futuresStateProvider(type: MSXKlineMarketType.uType))
              .symbolM
              .initPositionType,
          'ISOLATED');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('刷新失败保留已保存的选择并结束加载', (tester) async {
    final env = await mount(
      tester,
      submit: (_, __, ___, ____) async {},
      positions: () async => throw StateError('fixture refresh failure'),
    );
    await tester.tap(find.text(env.strings.full_warehouse));
    await tester.tap(find.text(env.strings.confirm));
    await tester.pumpAndSettle();
    expect(
        env.container
            .read(futuresStateProvider(type: MSXKlineMarketType.uType))
            .symbolM
            .initPositionType,
        'CROSSED');
    expect(find.byType(MSXFuturesMarginTypeDialog), findsNothing);
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('未登录不提交；登录后提交期间退出不应用结果', (tester) async {
    String? account;
    var requests = 0;
    var refreshes = 0;
    final pending = Completer<void>();
    final env = await mount(
      tester,
      account: () => account,
      submit: (_, __, ___, ____) {
        requests++;
        return pending.future;
      },
      positions: () async {
        refreshes++;
        return [];
      },
    );
    await tester.tap(find.text(env.strings.full_warehouse));
    await tester.tap(find.text(env.strings.confirm));
    await tester.pumpAndSettle();
    expect(requests, 0);
    account = 'test-session';
    await tester.tap(find.text(env.strings.confirm));
    await tester.pump(const Duration(milliseconds: 400));
    expect(requests, 1);
    account = null;
    pending.complete();
    await tester.pumpAndSettle();
    expect(refreshes, 0);
    expect(
        env.container
            .read(futuresStateProvider(type: MSXKlineMarketType.uType))
            .symbolM
            .initPositionType,
        'ISOLATED');
    expect(find.byType(MSXFuturesMarginTypeDialog), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('提交失败保留弹窗和旧值，不刷新；可重试', (tester) async {
    var refreshes = 0;
    var attempts = 0;
    final env = await mount(
      tester,
      submit: (_, __, ___, ____) async {
        attempts++;
        if (attempts == 1) throw StateError('fixture failure');
      },
      positions: () async {
        refreshes++;
        return [];
      },
    );
    await tester.tap(find.text(env.strings.full_warehouse));
    await tester.tap(find.text(env.strings.confirm));
    await tester.pumpAndSettle();
    expect(refreshes, 0);
    expect(find.byType(MSXFuturesMarginTypeDialog), findsOneWidget);
    expect(
        env.container
            .read(futuresStateProvider(type: MSXKlineMarketType.uType))
            .symbolM
            .initPositionType,
        'ISOLATED');
    await tester.tap(find.text(env.strings.confirm));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(refreshes, 1);
    expect(find.byType(MSXFuturesMarginTypeDialog), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
