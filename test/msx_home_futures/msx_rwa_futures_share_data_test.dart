import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';

enum _Entry { position, orderHistory, positionHistory }

class _ShareFixture {
  late WidgetRef ref;
  late BuildContext context;
  late MSXFuturesSymbolModel symbol;

  // 挂载真实本地化和 Provider 环境；行情、配置均由本地快照提供，无外部请求。
  Future<void> mount(WidgetTester tester, MSXKlineMarketType market,
      {bool withPrice = true, String profit = '-0.019'}) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Consumer(builder: (context, ref, _) {
          this.ref = ref;
          kGlobalRef = ref;
          this.context = context;
          return const SizedBox();
        })),
      ),
    ));
    await tester.pumpAndSettle();
    symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'aapl_usdt',
      'baseCoin': 'AAPL',
      'quoteCoin': 'USDT',
      'underlyingType': market.isCoinMode ? 'C_BASED' : 'U_BASED',
      'contractType': 'PERPETUAL',
      'contractSize': '0.001',
      'pricePrecision': 3,
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 8,
    });
    final notifier = ref.read(futuresStateProvider(type: market).notifier);
    notifier.updateAllSymbolList([symbol], complete: true);
    notifier.updateSymbol(symbol);
    if (withPrice) {
      final price = (Decimal.fromInt(100) + Decimal.parse(profit)).toString();
      notifier.updateTicker(
          MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': price}));
      notifier.updateMarkPrice(
          MSXFuturesPriceModel.fromMap({'s': 'aapl_usdt', 'p': price}));
    }
  }

  // 从实际入口构造分享模型，验证市场分支而非手工填充海报展示值。
  MSXJCFuturesShareModel share(
      MSXKlineMarketType market, _Entry entry, String profit) {
    switch (entry) {
      case _Entry.position:
        return showShareDialogDelData(
            ref,
            context,
            market,
            MSXJCCoinSelectedPrice.NEW,
            MSXFuturesPositionModel.fromMap({
              'symbol': 'aapl_usdt',
              'positionSide': 'LONG',
              'positionType': 'CROSSED',
              'positionSize': '1000',
              'entryPrice': '100',
              'isolatedMargin': '20',
              'leverage': 5,
            }));
      case _Entry.orderHistory:
        return shareModelWithOrderModel(
            ref,
            context,
            market,
            MSXJCCoinSelectedPrice.NEW,
            MSXFuturesOrderModel.fromMap({
              'symbol': 'aapl_usdt',
              'positionSide': 'LONG',
              'avgPrice': '100',
              'closeProfit': profit,
              'leverage': 5,
            }),
            Decimal.fromInt(20));
      case _Entry.positionHistory:
        return shareModelWithPositionHistoryModel(ref, context,
            coinType: market,
            priceType: MSXJCCoinSelectedPrice.NEW,
            model: MSXJCPositionHistoryModel.fromJson({
              'symbol': 'aapl_usdt',
              'positionSide': 'LONG',
              'closeOpenPrice': '100',
              'closePrice': '100.001',
              'closePositionSize': '1000',
              'startLeverage': 5,
              'closeProfit': profit,
            }),
            symbolModel: symbol);
    }
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  for (final market in [
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType
  ]) {
    for (final entry in _Entry.values) {
      for (final profit in ['-0.019', '0', '0.019']) {
        testWidgets('${market.name} ${entry.name} 盈亏 $profit 正常展示',
            (tester) async {
          final fixture = _ShareFixture();
          await fixture.mount(tester, market, profit: profit);
          final bean = fixture.share(market, entry, profit);
          final isHistory = entry != _Entry.position;
          final expectedProfit = profit == '-0.019'
              ? (isHistory ? '-0.02' : '-0.01')
              : (profit == '0' ? '+0.00' : '+0.01');
          final expectedRoi = profit == '-0.019'
              ? (entry == _Entry.positionHistory ? '-0.10%' : '-0.09%')
              : (profit == '0' ? '0.00%' : '0.09%');
          expect(bean.floatRealised, Decimal.parse(profit));
          expect(bean.value, expectedProfit);
          expect(bean.futuresRoiValue, expectedRoi);
          expect(bean.buySymble, 'USDT');

          if (profit == '-0.019') {
            // 打开真实弹窗并同时勾选两项，检查截图中的主值与收益率组合。
            showShareDialog(
                context: fixture.context,
                coinType: market,
                type: entry == _Entry.position
                    ? MSXFuturesShareType.position
                    : MSXFuturesShareType.history,
                bean: bean,
                shareTime: 0,
                priceText: '100');
            await tester.pumpAndSettle();
            final option =
                find.byKey(const Key('msx_futures_share_checkbox_roi'));
            await tester.ensureVisible(option);
            await tester.tap(option);
            await tester.pumpAndSettle();
            expect(find.text(expectedProfit), findsOneWidget);
            expect(find.text(expectedRoi), findsOneWidget);
            expect(find.text('--'), findsNothing);
            Navigator.of(fixture.context).pop();
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final market in [
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType,
  ]) {
    testWidgets('${market.name} 高精度面值的仓位历史收益率精确显示 58.00%', (tester) async {
      final fixture = _ShareFixture();
      await fixture.mount(tester, market);
      // 原始面值经 double 中转会使保证金偏大，收益率向下截断误显示 57.99%。
      fixture.symbol = MSXFuturesSymbolModel.fromMap({
        ...fixture.symbol.toMap(),
        'contractSize': '0.1234567890123456789',
        'contractSizeString': '0.1234567890123456789',
      });
      final bean = fixture.share(
          market, _Entry.positionHistory, '1432.09875254320987524');
      expect(bean.rawRoi, Decimal.fromInt(58));
      expect(bean.futuresRoiValue, '58.00%');
      expect(bean.value, '+1,432.09');
      fixture.ref
          .read(futuresStateProvider(type: market).notifier)
          .updateAllSymbolList([fixture.symbol], complete: true);
      final combined = shareHistoryModelList(fixture.ref, fixture.context,
          coinType: market,
          priceType: MSXJCCoinSelectedPrice.NEW,
          modelList: [
            MSXJCPositionHistoryModel.fromJson({
              'symbol': 'aapl_usdt',
              'closeOpenPrice': '100',
              'closePositionSize': '1000',
              'startLeverage': 5,
              'closeProfit': '1432.09875254320987524',
            })
          ]);
      expect(combined.rawRoi, Decimal.fromInt(58));
      expect(combined.futuresRoiValue, '58.00%');
    });
  }

  for (final entry in [_Entry.orderHistory, _Entry.positionHistory]) {
    testWidgets('RWA ${entry.name} 缺少当前行情仍展示历史盈亏', (tester) async {
      final fixture = _ShareFixture();
      await fixture.mount(tester, MSXKlineMarketType.rwaFutures,
          withPrice: false);
      final bean =
          fixture.share(MSXKlineMarketType.rwaFutures, entry, '-0.019');
      expect(bean.value, '-0.02');
      expect(bean.floatRealised, Decimal.parse('-0.019'));
      expect(bean.futuresRoiValue,
          entry == _Entry.positionHistory ? '-0.10%' : '-0.09%');
    });

    testWidgets('币本位 ${entry.name} 继续按币种精度展示', (tester) async {
      final fixture = _ShareFixture();
      await fixture.mount(tester, MSXKlineMarketType.cType);
      final bean =
          fixture.share(MSXKlineMarketType.cType, entry, '-0.019123459');
      expect(bean.value, '-0.01912346');
      expect(bean.floatRealised, Decimal.parse('-0.019123459'));
    });
  }
}
