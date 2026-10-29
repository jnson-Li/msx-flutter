import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_header_price.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_price_basis_selector.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_dropdown_menu.dart';
import 'package:msx/msx_widgets/msx_stock_quote_info.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  test('missing storage stays on latest price', () {
    expect(msxKlinePriceBasisFromStored(null), MSXKlinePriceBasis.latest);
    expect(msxKlinePriceBasisFromStored(''), MSXKlinePriceBasis.latest);
    expect(msxKlinePriceBasisFromStored('latest'), MSXKlinePriceBasis.latest);
    expect(msxKlinePriceBasisFromStored('mark'), MSXKlinePriceBasis.mark);
    expect(msxKlinePriceBasisMenuOrder, [
      MSXKlinePriceBasis.latest,
      MSXKlinePriceBasis.mark,
    ]);
  });

  test('latest price keeps ticker change and latest equivalent', () {
    final displayed = msxKlineDisplayedPrice(
      basis: MSXKlinePriceBasis.latest,
      latestPrice: '228.72',
      markPrice: '230',
      latestChangeRate: '0.0604',
      openPrice: '200',
      rawOpen: '180',
      latestPriceCompare: 1,
      markPriceCompare: -1,
      latestEqPrice: '228.72',
      markEqPrice: '230.00',
    );

    expect(displayed.price, '228.72');
    expect(displayed.changeRate, '0.0604');
    expect(displayed.equivalentConverted, '228.72');
    expect(displayed.priceCompare, 1);
  });

  test('mark price recalculates change and uses mark equivalent', () {
    final displayed = msxKlineDisplayedPrice(
      basis: MSXKlinePriceBasis.mark,
      latestPrice: '228.72',
      markPrice: '230',
      latestChangeRate: '0.0604',
      openPrice: '200',
      rawOpen: '180',
      latestPriceCompare: 1,
      markPriceCompare: -1,
      latestEqPrice: '228.72',
      markEqPrice: '230.00',
    );

    expect(displayed.price, '230');
    expect(Decimal.parse(displayed.changeRate!), Decimal.parse('0.15'));
    expect(displayed.equivalentConverted, '230.00');
    expect(displayed.priceCompare, -1);
    expect(
      msxKlineFormatEquivalent(converted: '230.00', unit: '\$'),
      '≈\$230.00',
    );
  });

  test('mark change falls back to raw open and stays empty without an open',
      () {
    final fromRawOpen = msxKlineMarkChangeRate(
      markPrice: '190',
      openPrice: null,
      rawOpen: '200',
    );
    final fromInvalidOpen = msxKlineMarkChangeRate(
      markPrice: '210',
      openPrice: '0',
      rawOpen: '200',
    );
    final missing = msxKlineDisplayedPrice(
      basis: MSXKlinePriceBasis.mark,
      latestPrice: '228.72',
      markPrice: '230',
      latestChangeRate: '0.0604',
      openPrice: null,
      rawOpen: null,
      latestPriceCompare: 1,
      markPriceCompare: null,
    );

    expect(Decimal.parse(fromRawOpen!), Decimal.parse('-0.05'));
    expect(Decimal.parse(fromInvalidOpen!), Decimal.parse('0.05'));
    expect(missing.price, '230');
    expect(missing.changeRate, isNull);
    expect(msxKlineFormatEquivalent(converted: null, unit: '\$'), isNull);
    expect(msxKlineFormatEquivalent(converted: '', unit: '\$'), isNull);
  });

  test('ticker without timezone open clears the previous open', () {
    final previous = MSXMarketCurrentHeaderWidgetModel(
      price: '188',
      open: '200',
      rawOpen: '180',
      markPrice: '190',
      markEqPrice: '190.00',
      markPriceCompare: -1,
    );
    // copyWith 会把空今开留成 200，标记价涨跌幅就会继续用旧时区开盘价。
    expect(previous.copyWith(open: null, rawOpen: '181').open, '200');

    final next = msxKlineApplyTickerOpen(
      previous.copyWith(price: '191', rawOpen: '181', changeRate: '0.02'),
      null,
    );

    expect(next.open, isNull);
    expect(next.price, '191');
    expect(next.markPrice, '190');
    expect(next.markEqPrice, '190.00');
    expect(next.markPriceCompare, -1);
    final rate = msxKlineMarkChangeRate(
      markPrice: next.markPrice,
      openPrice: next.open,
      rawOpen: next.rawOpen,
    );
    expect(
      rate,
      msxKlineMarkChangeRate(
        markPrice: '190',
        openPrice: null,
        rawOpen: '181',
      ),
    );
    expect(
      rate,
      isNot(
        msxKlineMarkChangeRate(
          markPrice: '190',
          openPrice: '200',
          rawOpen: '181',
        ),
      ),
    );
  });

  test('ticker open replaces the previous timezone open', () {
    final previous = MSXMarketCurrentHeaderWidgetModel(open: '200');

    final next = msxKlineApplyTickerOpen(previous.copyWith(), '210');

    expect(next.open, '210');
  });

  test('mark update keeps latest price and open, and refreshes mark fields',
      () {
    final previous = MSXMarketCurrentHeaderWidgetModel(
      price: '228.72',
      changeRate: '0.0604',
      open: '200',
      rawOpen: '180',
      markPrice: '230',
      markPriceCompare: -1,
      markEqPrice: '228.00',
    );

    final next = msxKlineHeaderAfterMarkPrice(
      previous: previous,
      price: '231',
      equivalent: '231.00',
    );
    final unchanged = msxKlineHeaderAfterMarkPrice(
      previous: next,
      price: '231',
      equivalent: null,
    );
    final fresh = msxKlineHeaderAfterMarkPrice(
      previous: null,
      price: '230',
      equivalent: null,
    );

    expect(next.price, '228.72');
    expect(next.changeRate, '0.0604');
    expect(next.open, '200');
    expect(next.markPrice, '231');
    expect(next.markPriceCompare, 1);
    expect(next.markEqPrice, '231.00');
    expect(next.isEnableMarkPrice, isTrue);
    expect(unchanged.markPriceCompare, 1);
    expect(unchanged.markEqPrice, '231.00');
    expect(fresh.open, isNull);
    expect(fresh.price, isNull);
    expect(fresh.markPrice, '230');
    expect(fresh.markPriceCompare, isNull);
    expect(fresh.markEqPrice, isNull);
  });

  test('mark tick compare ignores missing and unchanged prices', () {
    expect(msxKlinePriceTickCompare(null, '230'), isNull);
    expect(msxKlinePriceTickCompare('230', '230'), isNull);
    expect(msxKlinePriceTickCompare('230', '231'), 1);
    expect(msxKlinePriceTickCompare('230', '229'), -1);
  });

  test('mark headline does not replace the extended session quote', () {
    final view = buildRwaSpotQuote(
      live: const MSXRwaSpotLiveQuote(
        close: '340.44',
        changeRate: '0.0069',
        changeValue: '-0.03',
        open: '338.10',
        session: 'PRE_MARKET',
        eventTime: 1792230941139,
        quote: 'usdt',
        fiatPrice: '≈\$340.44',
        pricePrecision: 2,
      ),
      ext: null,
      chinese: true,
      mainPrice: const MSXRwaQuoteMainPrice(
        close: '350.5',
        changeRate: '0.02',
        fiatPrice: '≈\$350.50',
      ),
    );

    expect(view.data.price, '350.50');
    expect(view.data.fiatPrice, '≈\$350.50');
    expect(view.data.changePercent, '+2.00%');
    expect(view.data.trend, MSXQuoteTrend.up);
    expect(view.extended?.price, '340.44');
    expect(view.extended?.changePercent, '+0.69%');
    expect(view.extended?.change, '-0.03');
  });

  testWidgets('dropdown lists latest price before mark price', (tester) async {
    MSXKlinePriceBasis? selected;
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXKlinePriceBasisSelector(
              basis: MSXKlinePriceBasis.latest,
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('最新价格'), findsOneWidget);
    await tester.tap(find.byKey(MSXKlinePriceBasisSelector.triggerKey));
    await tester.pumpAndSettle();

    final menuTexts = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(MSXDropdownMenu),
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data)
        .toList();
    expect(menuTexts, ['最新价格', '标记价格']);

    await tester.tap(find.text('标记价格'));
    await tester.pumpAndSettle();
    expect(selected, MSXKlinePriceBasis.mark);
  });

  testWidgets('price basis tap does not expand the RWA quote', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXStockQuoteInfo(
              data: const MSXStockQuoteData(
                price: '228.72',
                fiatPrice: '≈\$228.72',
                changePercent: '+0.59%',
                trend: MSXQuoteTrend.up,
              ),
              priceBasisSelector: MSXKlinePriceBasisSelector(
                basis: MSXKlinePriceBasis.mark,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MSXKlinePriceBasisSelector.triggerKey));
    await tester.pumpAndSettle();

    expect(find.byKey(MSXStockQuoteInfo.detailKey), findsNothing);
    expect(find.text('标记价格'), findsWidgets);
  });
}
