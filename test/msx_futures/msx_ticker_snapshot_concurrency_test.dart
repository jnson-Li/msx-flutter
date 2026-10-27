import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

MSXFuturesTickertModel ticker(String symbol, String price, {double time = 0}) =>
    MSXFuturesTickertModel.fromMap({'s': symbol, 'c': price, 't': time});

void main() {
  // 直接驱动真实 Provider 模拟 HTTP/WS 到达顺序，不依赖网络、账户或本机时钟。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    group(market.name, () {
      late ProviderContainer container;
      late MSXFuturesSateNotifier notifier;
      MSXFuturesState state() =>
          container.read(futuresStateProvider(type: market));
      String? price(String symbol) => state()
          .allCoinTickersMap
          .values
          .where((e) => e.s.trim().toLowerCase() == symbol.toLowerCase())
          .lastOrNull
          ?.c;
      void live(String symbol, String value, {double time = 0}) =>
          notifier.updateAllCoinTickerList([ticker(symbol, value, time: time)],
              snapshot: false);
      void snapshot(
              MSXFuturesTickerSnapshot request, String symbol, String value,
              {double time = 0}) =>
          notifier.updateAllCoinTickerList([ticker(symbol, value, time: time)],
              snapshotRequest: request);
      setUp(() {
        container = ProviderContainer();
        notifier = container.read(futuresStateProvider(type: market).notifier);
        notifier.updateSymbol(
            MSXFuturesSymbolModel.fromMap({'symbol': 'aapl_usdt'}));
      });
      tearDown(() => container.dispose());

      test('first snapshot and consecutive timestamp-free refreshes work', () {
        snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '100');
        expect(price('aapl_usdt'), '100');
        snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '101');
        expect(price('aapl_usdt'), '101');
        snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '102');
        expect(price('aapl_usdt'), '102');
      });

      test(
          'either missing timestamp allows refresh when no live update occurred',
          () {
        for (final times in [
          [0.0, 1700000000000.0],
          [1700000000000.0, 0.0],
          [0.0, double.nan]
        ]) {
          live('aapl_usdt', '100', time: times.first);
          snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '101',
              time: times.last);
          expect(price('aapl_usdt'), '101');
        }
      });

      test('only the symbol updated during HTTP is protected', () {
        live('aapl_usdt', '100');
        live('googl_usdt', '200');
        final request = notifier.beginTickerSnapshot();
        live('aapl_usdt', '110');
        notifier.updateAllCoinTickerList([
          ticker('aapl_usdt', '101'),
          ticker('googl_usdt', '201'),
        ], snapshotRequest: request);
        expect(price('aapl_usdt'), '110');
        expect(price('googl_usdt'), '201');
      });

      test('timestamp-free live update first arriving during HTTP is protected',
          () {
        final request = notifier.beginTickerSnapshot();
        live('aapl_usdt', '110');
        snapshot(request, 'aapl_usdt', '101');
        expect(price('aapl_usdt'), '110');
        snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '111');
        expect(price('aapl_usdt'), '111');
      });

      test(
          'a valid HTTP time cannot establish freshness against untimed live update',
          () {
        final request = notifier.beginTickerSnapshot();
        live('aapl_usdt', '110');
        snapshot(request, 'aapl_usdt', '101', time: 1700000000000);
        expect(price('aapl_usdt'), '110');
      });

      test('comparable server timestamps take precedence and normalize seconds',
          () {
        live('aapl_usdt', '100', time: 1700000000000);
        final request = notifier.beginTickerSnapshot();
        live('aapl_usdt', '110', time: 1700000010);
        snapshot(request, 'aapl_usdt', '101', time: 1700000005);
        expect(price('aapl_usdt'), '110');
        snapshot(request, 'aapl_usdt', '120', time: 1700000020000);
        expect(price('aapl_usdt'), '120');
      });

      test('older timed snapshot is rejected even without concurrent updates',
          () {
        live('aapl_usdt', '110', time: 1700000010);
        snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '100',
            time: 1700000000);
        expect(price('aapl_usdt'), '110');
      });

      test('late response of older HTTP cannot overwrite newer HTTP response',
          () {
        live('aapl_usdt', '100');
        final first = notifier.beginTickerSnapshot();
        final second = notifier.beginTickerSnapshot();
        snapshot(second, 'aapl_usdt', '120');
        snapshot(first, 'aapl_usdt', '110');
        expect(price('aapl_usdt'), '120');
      });

      test('newer HTTP can follow older HTTP without being mistaken for WS',
          () {
        live('aapl_usdt', '100');
        final first = notifier.beginTickerSnapshot();
        final second = notifier.beginTickerSnapshot();
        snapshot(first, 'aapl_usdt', '110');
        snapshot(second, 'aapl_usdt', '120');
        expect(price('aapl_usdt'), '120');
      });

      test('single HTTP and batch HTTP share request ordering', () {
        final first = notifier.beginTickerSnapshot();
        final second = notifier.beginTickerSnapshot();
        snapshot(second, 'aapl_usdt', '120');
        expect(
            notifier.updateTicker(ticker('aapl_usdt', '110'),
                snapshotRequest: first),
            isFalse);
        expect(price('aapl_usdt'), '120');
        expect(
            notifier.updateTicker(ticker('aapl_usdt', '130'),
                snapshotRequest: notifier.beginTickerSnapshot()),
            isTrue);
        expect(price('aapl_usdt'), '130');
        expect(state().tickerM.c, '130');
      });

      test('batch WS protects current ticker against single HTTP', () {
        notifier.updateTicker(ticker('aapl_usdt', '100'));
        final request = notifier.beginTickerSnapshot();
        live('aapl_usdt', '120');
        expect(
            notifier.updateTicker(ticker('aapl_usdt', '110'),
                snapshotRequest: request),
            isFalse);
        expect(price('aapl_usdt'), '120');
        expect(state().tickerM.c, '100');
      });

      test('single and drawer WS both protect later HTTP merges', () {
        final first = notifier.beginTickerSnapshot();
        notifier.updateTicker(ticker('aapl_usdt', '120'));
        snapshot(first, 'aapl_usdt', '110');
        expect(price('aapl_usdt'), '120');
        final second = notifier.beginTickerSnapshot();
        notifier.updateAllCoinTicker(ticker('aapl_usdt', '130'));
        snapshot(second, 'aapl_usdt', '125');
        expect(price('aapl_usdt'), '130');
      });

      test('invalid prices do not replace cache or mark a live change', () {
        live('aapl_usdt', '100');
        final request = notifier.beginTickerSnapshot();
        for (final invalid in ['', '0', '-1', 'NaN']) {
          live('aapl_usdt', invalid);
        }
        snapshot(request, 'aapl_usdt', '110');
        expect(price('aapl_usdt'), '110');
        snapshot(notifier.beginTickerSnapshot(), 'aapl_usdt', '-1');
        expect(price('aapl_usdt'), '110');
      });

      test('another market cannot supply a snapshot token', () {
        final other = MSXFuturesSateNotifier(market == MSXKlineMarketType.uType
            ? MSXKlineMarketType.rwaFutures
            : MSXKlineMarketType.uType);
        addTearDown(other.dispose);
        snapshot(other.beginTickerSnapshot(), 'aapl_usdt', '100');
        expect(price('aapl_usdt'), isNull);
      });
    });
  }
}
