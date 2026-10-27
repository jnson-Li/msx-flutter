import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_symbol.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
  test('RWA futures market requests use the shared future-u path', () {
    expect(
      msxFuturesPublicMarketApi(MSXKlineMarketType.rwaFutures),
      'future-u',
    );
    expect(
      msxFuturesPublicMarketApi(MSXKlineMarketType.uType),
      'future-u',
    );
    expect(
      MSXKlineMarketType.rwaFutures.futuresTypeApi(),
      'future-u',
    );
    expect(MSXKlineMarketType.rwaFutures.futuresMarketKey(), 'rwa-futures');
  });

  test('symbol detail keeps contract config and ext snapshot', () {
    final snapshot = msxRwaFuturesSymbolDetailFromResponse(
      {
        'symbol': 'AAPL_USDT',
        'contractType': 'RWA',
        'productType': 'rwa',
        'baseCoin': 'AAPL',
        'quoteCoin': 'usdt',
        'pricePrecision': 2,
        'contractSize': '1',
        'isDisplay': true,
        'plates': [1],
        'ext_info': {
          'is_valid': true,
          'symbol': 'AAPL',
          'company_name': '苹果',
          'company_name_zh': '苹果公司',
          'company_name_en': 'Apple Inc.',
          'introduction_zh': '苹果公司简介',
          'introduction_en': 'Apple introduction',
          'listing_date': '1980-12-12',
          'high_price': 347.82,
          'prev_close_price': 342,
          'pe_ttm_ratio': 39.387,
          'total_market_val': 5.0125170628e12,
          'timestamp': 1792230797,
        },
      },
      'aapl_usdt',
    );

    expect(snapshot?.symbol.symbol, 'AAPL_USDT');
    expect(snapshot?.symbol.contractType, 'RWA');
    expect(snapshot?.symbol.pricePrecision, 2);
    expect(snapshot?.symbol.contractSize, 1);
    expect(snapshot?.ext?.companyName, '苹果');
    expect(snapshot?.ext?.companyNameZh, '苹果公司');
    expect(snapshot?.ext?.companyNameEn, 'Apple Inc.');
    expect(snapshot?.ext?.introductionZh, '苹果公司简介');
    expect(snapshot?.ext?.introductionEn, 'Apple introduction');
    expect(snapshot?.ext?.listingDate, '1980-12-12');
    expect(
      msxRwaLocalizedCompanyName(
        chinese: true,
        companyNameZh: snapshot?.ext?.companyNameZh,
        companyNameEn: snapshot?.ext?.companyNameEn,
      ),
      '苹果公司',
    );
    expect(
      msxRwaLocalizedCompanyName(
        chinese: false,
        companyNameZh: snapshot?.ext?.companyNameZh,
        companyNameEn: snapshot?.ext?.companyNameEn,
      ),
      'Apple Inc.',
    );
    expect(snapshot?.ext?.highPrice, 347.82);
    expect(snapshot?.ext?.timestamp, 1792230797000);
    expect(
      msxRwaFuturesSymbolDetailFromResponse(
        {'symbol': 'tsla_usdt'},
        'aapl_usdt',
      ),
      isNull,
    );
  });

  test('ticker keeps session, raw open and 24h change', () {
    final ticker = MSXFuturesTicker.fromJson(
      {
        's': 'aapl_usdt',
        'c': '340.44',
        'o': '338.10',
        'h': '351.90',
        'l': '334.65',
        'a': '1250',
        'v': '238000',
        'r': '0.0069',
        't': 1792230941139,
        'ss': 'CLOSED',
      },
      applyOpenPrice: false,
    );
    final model = ticker.toTickerModel();

    expect(model.close, '340.44');
    expect(model.rawOpen, '338.10');
    expect(model.changeRate, '0.0069');
    expect(model.marketSession, 'CLOSED');
    expect(model.eventTime, 1792230941139);
    expect(model.quantity, '1250');
    expect(model.volume, '238000');
  });

  test('depth topic is the incremental book and prices stay strings', () {
    final futuresTopic = FuturesTopic(
      FuturesEvent.depthUpdate,
      args: ['aapl_usdt'],
    );
    final spotTopic = SpotPublicTopic(
      SpotPublicEvent.depthUpdate,
      args: ['aapl_usdt'],
    );
    final update = MSXFuturesDepthUpdate.fromWsJson({
      't': 1792230945710,
      's': 'aapl_usdt',
      'fu': 11,
      'u': 12,
      'b': [
        ['340.34', '0.7256'],
      ],
      'a': [
        ['340.44', '0'],
      ],
    });

    expect(futuresTopic.key, 'depth_update@aapl_usdt');
    expect(spotTopic.key, 'depth_update@aapl_usdt');
    expect(update.firstUpdateId, 11);
    expect(update.lastUpdateId, 12);
    expect(update.bids?['340.34'], '0.7256');
    expect(update.asks?['340.44'], '0');
  });

  test('contract session uses the same schedule as spot', () {
    expect(
      msxRwaFuturesSessionPath,
      '/ex/future-u/market/public/rwa/contract/session',
    );
    final session = MSXRwaSpotSession.parse(
      {
        'symbolId': 103,
        'productType': 'CONTRACT',
        'state': 'CLOSED',
        'nextOpenTime': 1792396800000,
        'timezone': 'America/New_York',
        'reason': 'US_HOLIDAY_OR_WEEKEND',
        'tradingDate': '2026-10-16',
        'serverTime': 1792231508734,
        'canPlaceOrder': false,
        'canCancel': true,
        'isDst': true,
        'sessions': [
          {
            'session': 'PRE',
            'startAt': 1792137600000,
            'endAt': 1792157400000,
            'tradable': true,
          },
          {
            'session': 'REGULAR',
            'startAt': 1792157400000,
            'endAt': 1792180800000,
            'tradable': true,
          },
          {
            'session': 'POST',
            'startAt': 1792180800000,
            'endAt': 1792195200000,
            'tradable': true,
          },
          {
            'session': 'CLOSED',
            'startAt': 1792195200000,
            'endAt': 1792396800000,
            'tradable': false,
          },
        ],
      },
      receivedAtMillis: 1792231508734,
    );

    expect(session?.symbolId, 103);
    expect(session?.productType, 'CONTRACT');
    expect(session?.sessions.map((item) => item.session), [
      MSXMarketSession.preMarket,
      MSXMarketSession.regular,
      MSXMarketSession.afterHours,
      MSXMarketSession.closed,
    ]);
    expect(session?.toSchedule().daylightSaving, isTrue);
    expect(
      resolveRwaSpotSession(session!, session.serverTime),
      MSXMarketSession.closed,
    );
  });

  test('closed session from ticker ss is shown on the quote header', () {
    final view = buildRwaSpotQuote(
      live: const MSXRwaSpotLiveQuote(
        close: '340.44',
        changeRate: '0.0069',
        open: '338.10',
        session: 'CLOSED',
        eventTime: 1792230941139,
        quote: 'usdt',
        pricePrecision: 2,
      ),
      ext: null,
      chinese: true,
    );

    expect(view.session, MSXMarketSession.closed);
    expect(view.data.price, '340.44');
    expect(view.extended?.session, MSXMarketSession.closed);
  });
}
