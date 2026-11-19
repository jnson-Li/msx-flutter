import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_page.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _market = MSXKlineMarketType.rwaFutures;
const _symbol = 'TSM_USDT';
const _otherSymbol = 'AAPL_USDT';

MSXFuturesSymbolModel _contract(String symbol, int id,
        {bool inverse = false}) =>
    MSXFuturesSymbolModel.fromMap({
      'id': id,
      'symbol': symbol,
      'baseCoin': symbol.split('_').first,
      'quoteCoin': 'USDT',
      'underlyingType': inverse ? 'COIN_BASED' : 'U_BASED',
      'contractType': 'PERPETUAL',
      'contractSize': inverse ? '10' : '0.001',
      'baseCoinPrecision': 3,
      'pricePrecision': 2,
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 2,
    });

MSXFuturesLeverageResult _tier(String symbol, int max, {int nominal = 1000}) =>
    MSXFuturesLeverageResult(
      symbol: symbol,
      leverageBrackets: [
        MSXFuturesLeverageModel(
          maxLeverage: '$max',
          maxNominalValue: '$nominal',
          maintMarginRate: '0.01',
        ),
      ],
    );

// 挂载真实计算器路由和标签页，直接注入交易对及杠杆档位，隔离网络和原生插件。
class _CalculatorFixture {
  const _CalculatorFixture(this.container, this.router);

  final ProviderContainer container;
  final GoRouter router;
}

Future<_CalculatorFixture> _openCalculator(
  WidgetTester tester,
  MSXKlineMarketType market, {
  required List<MSXFuturesLeverageResult> tiers,
}) async {
  await Lokalise.initMock();
  await tester.binding.setSurfaceSize(const Size(440, 956));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final container = ProviderContainer();
  addTearDown(container.dispose);
  final contract = _contract(_symbol, 1, inverse: market.isCoinMode);
  container.read(futuresStateProvider(type: market).notifier)
    ..updateSymbol(contract)
    ..updateAllSymbolList([contract, _contract(_otherSymbol, 2)],
        complete: true)
    ..updateUnitType(MSXUnitType.cont)
    ..updateAllLeverList(tiers);
  final router = GoRouter(
    observers: [defaultLifecycleObserver],
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          return const SizedBox.shrink();
        }),
      ),
      GoRoute(
        path: '/calculator',
        builder: (context, state) => MSXFuturesCalculatorPage(coinType: market),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ),
  ));
  await tester.pumpAndSettle();
  router.push<void>('/calculator');
  await tester.pumpAndSettle();
  return _CalculatorFixture(container, router);
}

Future<void> _closeCalculator(WidgetTester tester, GoRouter router) async {
  router.pop();
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _selectTab(WidgetTester tester, String label) async {
  final tab = find.widgetWithText(Tab, label);
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

Finder get _input => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.enabled != false);

Future<void> _enter(WidgetTester tester, int index, String value) async {
  await tester.enterText(_input.at(index), value);
  await tester.pumpAndSettle();
}

Finder get _track => find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is MSXSliderPainter);

void _expectTrack(WidgetTester tester, double progress) {
  final rect = tester.getRect(_track);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.right, lessThan(440));
  final painter =
      tester.widget<CustomPaint>(_track).painter! as MSXSliderPainter;
  expect(painter.progress, closeTo(progress, 0.000001));
  expect(
    tester.renderObject(_track),
    paints
      ..line(
          p1: const Offset(0, 1), p2: Offset(painter.progress * rect.width, 1)),
  );
}

Finder _asset(String name) => find.byWidgetPredicate((widget) =>
    widget is SvgPicture &&
    (widget.bytesLoader as SvgAssetLoader).assetName == name);

void main() {
  testWidgets('RWA 低杠杆上限同步到轨道、盈亏、目标价和强平保证金提示', (tester) async {
    final fixture =
        await _openCalculator(tester, _market, tiers: [_tier(_symbol, 5)]);
    expect(find.text('20x'), findsNothing);
    _expectTrack(tester, 1);
    await _enter(tester, 0, '1000');
    await _enter(tester, 1, '100');
    await _enter(tester, 2, '111.6');
    expect(find.text('20.00 USDT'), findsOneWidget);
    expect(find.text('58.00%'), findsOneWidget);

    await _selectTab(tester, '目标价格');
    _expectTrack(tester, 1);
    await _enter(tester, 0, '1000');
    await _enter(tester, 1, '100');
    await _enter(tester, 2, '58');
    expect(find.text('111.60 USDT'), findsOneWidget);

    await _selectTab(tester, '强平价格');
    _expectTrack(tester, 1);
    await _enter(tester, 0, '1000');
    await _enter(tester, 1, '100');
    await _enter(tester, 2, '15');
    final context = tester.element(find.byType(MSXFuturesCalculatorPage));
    expect(find.text(Lt.of(context).calculator_liq_price_margin_tips),
        findsOneWidget);
    await _closeCalculator(tester, fixture.router);
  });

  testWidgets('普通合约默认 20x，选择低杠杆合约后重新取上限', (tester) async {
    final fixture = await _openCalculator(
      tester,
      MSXKlineMarketType.uType,
      tiers: [_tier(_symbol, 75), _tier(_otherSymbol, 5)],
    );
    _expectTrack(tester, 20 / 75);
    await _enter(tester, 0, '1000');
    await _enter(tester, 1, '100');
    await _enter(tester, 2, '102.9');
    expect(find.text('5.00 USDT'), findsOneWidget);
    expect(find.text('58.00%'), findsOneWidget);
    await tester.tap(find.text('TSMUSDT'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(ListTile), matching: find.textContaining('AAPL')));
    await tester.pumpAndSettle();
    expect(find.text('AAPLUSDT'), findsOneWidget);
    _expectTrack(tester, 1);
    await _closeCalculator(tester, fixture.router);
  });

  testWidgets('币本位目标价和保证金按反向合约公式计算', (tester) async {
    final fixture = await _openCalculator(tester, MSXKlineMarketType.cType,
        tiers: [_tier(_symbol, 5)]);
    await _selectTab(tester, '目标价格');
    _expectTrack(tester, 1);
    await _enter(tester, 0, '10');
    await _enter(tester, 1, '100');
    await _enter(tester, 2, '58');
    expect(find.text('0.20 TSM'), findsOneWidget);
    expect(find.text('113.12 USDT'), findsOneWidget);
    await _closeCalculator(tester, fixture.router);
  });

  testWidgets('可开在档位到达与切换杠杆时同步更新计算结果', (tester) async {
    final fixture = await _openCalculator(tester, _market, tiers: []);
    await _selectTab(tester, '可开');
    await _enter(tester, 0, '100');
    await _enter(tester, 1, '100');
    expect(find.text('0.00 USDT'), findsOneWidget);
    final notifier =
        fixture.container.read(futuresStateProvider(type: _market).notifier);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: _symbol, leverageBrackets: [
        ..._tier(_symbol, 4).leverageBrackets,
        ..._tier(_symbol, 5, nominal: 300).leverageBrackets,
      ]),
    ]);
    await tester.pumpAndSettle();
    _expectTrack(tester, 1);
    expect(find.text('300.00 USDT'), findsOneWidget);
    await tester
        .tap(_asset(MsximageAsset.assetSvgMsxFuturesIconCalculatorPlus));
    await tester.pumpAndSettle();
    _expectTrack(tester, 0.8);
    expect(find.text('400.00 USDT'), findsOneWidget);
    await _closeCalculator(tester, fixture.router);
  });

  testWidgets('开仓价格仅在有多条仓位时提供删除，编辑价格和删除立即重算均价', (tester) async {
    final fixture =
        await _openCalculator(tester, _market, tiers: [_tier(_symbol, 5)]);
    await _selectTab(tester, '开仓价格');
    final delete = _asset(MsximageAsset.assetSvgMsxFuturesIconDelete);
    expect(delete, findsNothing);
    expect(_input, findsNWidgets(2));
    await _enter(tester, 0, '100');
    await _enter(tester, 1, '1');
    expect(find.text('100.00 USDT'), findsOneWidget);
    await _enter(tester, 0, '100.58');
    expect(find.text('100.58 USDT'), findsOneWidget);
    await tester.tap(find.text('增加仓位'));
    await tester.pumpAndSettle();
    expect(delete, findsNWidgets(2));
    await _enter(tester, 2, '101.58');
    await _enter(tester, 3, '3');
    expect(find.text('101.33 USDT'), findsOneWidget);
    await tester.tap(delete.last);
    await tester.pumpAndSettle();
    expect(delete, findsNothing);
    expect(_input, findsNWidgets(2));
    expect(find.text('100.58 USDT'), findsOneWidget);
    await _closeCalculator(tester, fixture.router);
  });

  testWidgets('共用滑杆超过上限时限制绘制，合法交互仍返回原有数值', (tester) async {
    await tester.binding.setSurfaceSize(const Size(440, 956));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final changes = <int>[];
    Future<void> showSlider(int current) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: MSXFuturesLeverSliderWidget(
                maxLever: 5,
                currentLever: current,
                valueChanged: changes.add,
              ),
            ),
          ),
        ));
    await showSlider(20);
    _expectTrack(tester, 1);
    await showSlider(2);
    _expectTrack(tester, 0.4);
    await showSlider(-1);
    _expectTrack(tester, 0);
    expect(changes, isEmpty);

    final rect = tester.getRect(_track);
    await tester.tapAt(Offset(rect.right - 2, rect.center.dy));
    await tester.pumpAndSettle(const Duration(milliseconds: 250));
    expect(changes, [5]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('直接使用底层滑杆时异常初始比例也不会画出轨道', (tester) async {
    await tester.binding.setSurfaceSize(const Size(440, 956));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            height: 50,
            child: MSXJCDiamondNodeSlisder(
              width: 280,
              value: 4,
              valueChanged: (_) {},
            ),
          ),
        ),
      ),
    ));
    _expectTrack(tester, 1);
    expect(tester.takeException(), isNull);
  });
}
