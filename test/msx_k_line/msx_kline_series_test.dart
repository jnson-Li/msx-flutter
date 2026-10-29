import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';

void main() {
  test('only usdt-m and rwa futures follow the mark kline series', () {
    expect(
      msxKlineSeriesFollowsPriceBasis(MSXKlineMarketType.uType),
      isTrue,
    );
    expect(
      msxKlineSeriesFollowsPriceBasis(MSXKlineMarketType.rwaFutures),
      isTrue,
    );
    for (final market in [
      MSXKlineMarketType.spot,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.deUType,
      MSXKlineMarketType.forceType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
    ]) {
      expect(msxKlineSeriesFollowsPriceBasis(market), isFalse,
          reason: market.name);
    }

    expect(
      msxKlineUsesMarkSeries(
        marketType: MSXKlineMarketType.uType,
        basis: MSXKlinePriceBasis.mark,
      ),
      isTrue,
    );
    expect(
      msxKlineUsesMarkSeries(
        marketType: MSXKlineMarketType.rwaFutures,
        basis: MSXKlinePriceBasis.latest,
      ),
      isFalse,
    );
    expect(
      msxKlineUsesMarkSeries(
        marketType: MSXKlineMarketType.cType,
        basis: MSXKlinePriceBasis.mark,
      ),
      isFalse,
    );
  });

  test('portrait header selector stays with markets whose chart follows', () {
    expect(
      msxKlineHeaderEnablesPriceBasis(MSXKlineMarketType.uType),
      isTrue,
    );
    expect(
      msxKlineHeaderEnablesPriceBasis(MSXKlineMarketType.rwaFutures),
      isTrue,
    );
    for (final market in [
      MSXKlineMarketType.spot,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.deUType,
      MSXKlineMarketType.deCType,
      MSXKlineMarketType.forceType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
      MSXKlineMarketType.margin,
      MSXKlineMarketType.stock,
      MSXKlineMarketType.onChainType,
    ]) {
      expect(msxKlineHeaderEnablesPriceBasis(market), isFalse,
          reason: market.name);
    }
  });

  test('fullscreen keeps the stored mark series for usdt-m and rwa', () {
    expect(
      msxKlineFullscreenSeries(
        marketType: MSXKlineMarketType.uType,
        stored: MSXKlinePriceBasis.mark,
      ),
      MSXKlinePriceBasis.mark,
    );
    expect(
      msxKlineFullscreenSeries(
        marketType: MSXKlineMarketType.rwaFutures,
        stored: MSXKlinePriceBasis.mark,
      ),
      MSXKlinePriceBasis.mark,
    );
    expect(
      msxKlineFullscreenSeries(
        marketType: MSXKlineMarketType.uType,
        stored: MSXKlinePriceBasis.latest,
      ),
      MSXKlinePriceBasis.latest,
    );
    expect(
      msxKlineFullscreenSeries(
        marketType: MSXKlineMarketType.cType,
        stored: MSXKlinePriceBasis.mark,
      ),
      MSXKlinePriceBasis.latest,
    );
    expect(
      msxKlineFullscreenSeries(
        marketType: MSXKlineMarketType.spot,
        stored: MSXKlinePriceBasis.mark,
      ),
      MSXKlinePriceBasis.latest,
    );
  });

  test('mark stream symbol replaces the quote currency', () {
    expect(msxKlineMarkStreamSymbol('btc_usdt'), 'btc_mark');
    expect(msxKlineMarkStreamSymbol('aapl_usdt'), 'aapl_mark');
    expect(msxKlineMarkStreamSymbol('1000pepe_usdt'), '1000pepe_mark');
    expect(msxKlineMarkStreamSymbol('BTC_USDT'), 'btc_mark');
    expect(msxKlineMarkStreamSymbol('btc'), isNull);
    expect(msxKlineMarkStreamSymbol('_usdt'), isNull);
    expect(msxKlineMarkStreamSymbol('btc_'), isNull);
  });

  test('mark kline query and topic differ from the latest price request', () {
    final latest = msxFuturesKlineQueryParameters(
      symbol: 'btc_usdt',
      interval: '15m',
      timezone: 28800,
      limit: 500,
    );
    final mark = msxFuturesKlineQueryParameters(
      symbol: 'btc_usdt',
      interval: '15m',
      timezone: 28800,
      limit: 500,
      priceType: msxKlineMarkPriceType,
    );

    expect(latest.containsKey('priceType'), isFalse);
    expect(latest['symbol'], 'btc_usdt');
    expect(mark['symbol'], 'btc_usdt');
    expect(mark['priceType'], 'mark');

    expect(
      msxFuturesKlineTopicArgs(
        rwa: false,
        symbol: 'btc_usdt',
        interval: '15m',
        timezone: 28800,
        markSeries: false,
      ),
      ['btc_usdt', '15m', 28800],
    );
    expect(
      msxFuturesKlineTopicArgs(
        rwa: false,
        symbol: 'btc_usdt',
        interval: '15m',
        timezone: 28800,
        markSeries: true,
      ),
      ['btc_mark', '15m', 28800],
    );
    expect(
      msxFuturesKlineTopicArgs(
        rwa: true,
        symbol: 'aapl_usdt',
        interval: '15m',
        timezone: 28800,
        markSeries: false,
      ),
      ['aapl_usdt', '15m'],
    );
    expect(
      msxFuturesKlineTopicArgs(
        rwa: true,
        symbol: 'aapl_usdt',
        interval: '15m',
        timezone: 28800,
        markSeries: true,
      ),
      ['aapl_mark', '15m'],
    );
  });

  test('mark push is accepted only on the mark stream symbol', () {
    expect(
      msxKlineAcceptsStreamSymbol(
        tradingSymbol: 'btc_usdt',
        streamSymbol: 'btc_usdt',
        markSeries: false,
      ),
      isTrue,
    );
    expect(
      msxKlineAcceptsStreamSymbol(
        tradingSymbol: 'btc_usdt',
        streamSymbol: 'btc_mark',
        markSeries: false,
      ),
      isFalse,
    );
    expect(
      msxKlineAcceptsStreamSymbol(
        tradingSymbol: 'aapl_usdt',
        streamSymbol: 'aapl_mark',
        markSeries: true,
      ),
      isTrue,
    );
    expect(
      msxKlineAcceptsStreamSymbol(
        tradingSymbol: 'aapl_usdt',
        streamSymbol: 'aapl_usdt',
        markSeries: true,
      ),
      isFalse,
    );
  });
}
