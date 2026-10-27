import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_select_price_benchmark_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Finder pnlText(String value) => find.descendant(
        of: find.ancestor(
          of: find.text('未实现盈亏'),
          matching: find.byType(Row),
        ),
        matching: find.text(value),
      );

  MSXFuturesPositionModel position({String size = '1000'}) =>
      MSXFuturesPositionModel.fromMap({
        'symbol': 'aapl_usdt',
        'positionSide': 'LONG',
        'positionType': 'CROSS',
        'positionSize': size,
        'entryPrice': '300',
        'leverage': 20,
      });

  // 挂载真实收益率弹层，使用本地行情和配置快照，不依赖 HTTP、WS 或原生存储。
  Future<ProviderContainer> mount(
      WidgetTester tester, MSXKlineMarketType market,
      {bool withPrices = true,
      bool inverse = false,
      MSXJCCoinSelectedPrice basis = MSXJCCoinSelectedPrice.NEW}) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'aapl_usdt',
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'underlyingType': inverse ? 'C_BASED' : 'U_BASED',
      'contractSize': inverse ? '100' : '0.001',
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 8,
    });
    final notifier =
        container.read(futuresStateProvider(type: market).notifier);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateSymbol(symbol);
    if (withPrices) {
      notifier.updateTicker(MSXFuturesTickertModel.fromMap({
        's': 'aapl_usdt',
        'c': '350',
      }));
      notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
        's': 'aapl_usdt',
        'p': '340',
        'type': MSXJCCoinSelectedPrice.MARK.name,
      }));
    }
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            return MSXSelectPriceBenchmarkWidget(
              coinType: market,
              positionModel: position(),
              jCCoinSelectedPrice: basis,
              onChange: (_) {},
            );
          })),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return container;
  }

  for (final market in [
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType
  ]) {
    testWidgets('${market.name} 首次打开即显示盈亏且切换价格立即重算', (tester) async {
      await mount(tester, market);
      expect(pnlText('+50.00 USDT'), findsOneWidget);
      await tester.tap(find.text('标记价格'));
      await tester.pumpAndSettle();
      expect(pnlText('+40.00 USDT'), findsOneWidget);
      await tester.tap(find.text('最新价格'));
      await tester.pumpAndSettle();
      expect(pnlText('+50.00 USDT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('使用传入的标记价基准初始化', (tester) async {
    await mount(tester, MSXKlineMarketType.rwaFutures,
        basis: MSXJCCoinSelectedPrice.MARK);
    expect(pnlText('+40.00 USDT'), findsOneWidget);
  });

  testWidgets('持仓更新无需新行情即可更新盈亏，移除后显示未知', (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final container = await mount(tester, market);
    final notifier =
        container.read(futuresStateProvider(type: market).notifier);
    notifier.updateAllPositionList([position(size: '2000')]);
    await tester.pumpAndSettle();
    expect(pnlText('+100.00 USDT'), findsOneWidget);
    notifier.updateAllPositionList([]);
    await tester.pumpAndSettle();
    expect(pnlText('-- USDT'), findsOneWidget);
    expect(find.textContaining('+--'), findsNothing);
    notifier.updateAllPositionList([position()]);
    await tester.pumpAndSettle();
    expect(pnlText('+50.00 USDT'), findsOneWidget);
  });

  testWidgets('行情未就绪显示未知，行情到达后更新', (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final container = await mount(tester, market, withPrices: false);
    expect(pnlText('-- USDT'), findsOneWidget);
    // 未知占位不携带正负号，切换价格基准也不能拼出 +--。
    expect(find.textContaining('+--'), findsNothing);
    await tester.tap(find.text('标记价格'));
    await tester.pumpAndSettle();
    expect(pnlText('-- USDT'), findsOneWidget);
    expect(find.textContaining('+--'), findsNothing);
    await tester.tap(find.text('最新价格'));
    await tester.pumpAndSettle();
    expect(pnlText('-- USDT'), findsOneWidget);
    expect(find.textContaining('+--'), findsNothing);
    container.read(futuresStateProvider(type: market).notifier).updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': '290'}));
    await tester.pumpAndSettle();
    expect(pnlText('-10.00 USDT'), findsOneWidget);
  });

  testWidgets('币本位仍按反向公式及基础币精度展示', (tester) async {
    await mount(tester, MSXKlineMarketType.cType, inverse: true);
    // 1000 张 × 100 面值 × (1/300 - 1/350)，不得套用 U 本位价格差公式。
    expect(pnlText('+47.61904761 AAPL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('标记价更新及缺失配置恢复后同步展示', (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final container =
        await mount(tester, market, basis: MSXJCCoinSelectedPrice.MARK);
    final notifier =
        container.read(futuresStateProvider(type: market).notifier);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'aapl_usdt',
      'p': '310',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    await tester.pumpAndSettle();
    expect(pnlText('+10.00 USDT'), findsOneWidget);
    final symbols =
        container.read(futuresStateProvider(type: market)).allSymbolList;
    notifier.updateAllSymbolList([]);
    await tester.pumpAndSettle();
    expect(pnlText('-- '), findsOneWidget);
    notifier.updateAllSymbolList(symbols);
    await tester.pumpAndSettle();
    expect(pnlText('+10.00 USDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
