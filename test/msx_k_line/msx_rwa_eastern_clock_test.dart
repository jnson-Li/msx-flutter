import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_widgets/msx_stock_quote_info.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  test('eastern clock follows the instant, including daylight saving', () {
    final summer = DateTime.utc(2026, 10, 30, 7, 6);
    final summerLocal = DateTime.fromMillisecondsSinceEpoch(
      summer.millisecondsSinceEpoch,
    );
    expect(MSXMarketSessionSchedule.easternClock(summer), '03:06');
    expect(MSXMarketSessionSchedule.easternClock(summerLocal), '03:06');
    expect(msxRwaEasternClock(summer.millisecondsSinceEpoch), '03:06');

    // 2026-01-15 08:03 UTC 仍是冬令时，美东为 UTC-5。
    expect(
      MSXMarketSessionSchedule.easternClock(DateTime.utc(2026, 1, 15, 8, 3)),
      '03:03',
    );
    // 夏令时开始：2026-03-08 07:00 UTC 起美东从 02:00 拨到 03:00。
    expect(
      MSXMarketSessionSchedule.easternClock(DateTime.utc(2026, 3, 8, 6, 59)),
      '01:59',
    );
    expect(
      MSXMarketSessionSchedule.easternClock(DateTime.utc(2026, 3, 8, 7)),
      '03:00',
    );
    expect(
      MSXMarketSessionSchedule.easternClockRefreshDelay(
        DateTime.utc(2026, 10, 30, 7, 6, 50),
      ),
      const Duration(seconds: 10),
    );
    expect(
      MSXMarketSessionSchedule.easternClockRefreshDelay(
        DateTime.utc(2026, 10, 30, 7, 7),
      ),
      const Duration(minutes: 1),
    );
  });

  test('quote header clock uses device time instead of a market timestamp', () {
    final view = buildRwaSpotQuote(
      live: const MSXRwaSpotLiveQuote(
        close: '352.05',
        changeRate: '0.0168',
        session: 'CLOSED',
        quote: 'usdt',
      ),
      ext: null,
      chinese: true,
      now: () => DateTime.utc(2026, 1, 15, 8, 3),
    );

    expect(view.extended?.deviceEasternClock, isTrue);
    expect(view.extended?.time, '03:03');
  });

  testWidgets('extended row shows device eastern time and advances each minute',
      (tester) async {
    final start = DateTime.utc(2026, 10, 30, 7, 6, 50);
    var offset = Duration.zero;
    await _pumpQuote(
      tester,
      now: () => start.add(offset),
      extended: const MSXStockExtendedQuote(
        session: MSXMarketSession.regular,
        price: '352.05',
        currency: 'USDT',
        time: '11:14',
        deviceEasternClock: true,
      ),
    );

    try {
      expect(find.text('03:06 美东时间'), findsOneWidget);
      expect(find.text('11:14 美东时间'), findsNothing);

      offset = const Duration(seconds: 10);
      await tester.pump(const Duration(seconds: 10));

      expect(find.text('03:07 美东时间'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('fixed extended time stays when the device clock is off',
      (tester) async {
    await _pumpQuote(
      tester,
      extended: const MSXStockExtendedQuote(
        session: MSXMarketSession.preMarket,
        price: '226.04',
        time: '11:14',
      ),
    );

    expect(find.text('11:14 美东时间'), findsOneWidget);
  });

  testWidgets('closed session hides the clock and eastern time label',
      (tester) async {
    await _pumpQuote(
      tester,
      extended: const MSXStockExtendedQuote(
        session: MSXMarketSession.closed,
        price: '352.05',
        currency: 'USDT',
        changePercent: '+1.68%',
        time: '11:14',
        deviceEasternClock: true,
      ),
    );

    expect(find.byKey(MSXStockQuoteInfo.extendedTimeKey), findsNothing);
    expect(find.textContaining('美东时间'), findsNothing);
    expect(find.textContaining('11:14'), findsNothing);
    expect(find.textContaining('休市'), findsOneWidget);
  });
}

Future<void> _pumpQuote(
  WidgetTester tester, {
  required MSXStockExtendedQuote extended,
  DateTime Function()? now,
}) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXStockQuoteInfo(
            now: now,
            data: const MSXStockQuoteData(price: '352.05'),
            extendedQuote: extended,
          ),
        ),
      ),
    ),
  );
  // 本地化会再排一帧。这里停在动画结束，不把分钟定时器提前触发。
  await tester.pumpAndSettle(const Duration(milliseconds: 50));
}
