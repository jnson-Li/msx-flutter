import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_rwa_contract_types.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_home_futures/msx_futures_symbol_selector.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_futures_pair_selection.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';

void main() {
  group('RWA futures contract fields', () {
    test(
        'uses the U gateway with independent RWA identity and futures behavior',
        () {
      expect(MSXKlineMarketType.rwaFutures.futuresTypeApi(), 'future-u');
      expect(MSXKlineMarketType.rwaFutures.isSpot, isFalse);
      expect(MSXKlineMarketType.rwaFutures.isFutureU, isTrue);
      expect(MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures).getApi(),
          'future-u');
    });

    test('shows the closed tag only on the RWA futures header', () {
      expect(
        shouldShowRwaFuturesClosedTag(MSXKlineMarketType.rwaFutures),
        isTrue,
      );
      expect(
        shouldShowRwaFuturesClosedTag(MSXKlineMarketType.uType),
        isFalse,
      );
      expect(
        shouldShowRwaFuturesClosedTag(MSXKlineMarketType.cType),
        isFalse,
      );
    });

    test('derives the RWA futures closed tag from session state', () {
      final now = DateTime.utc(2026, 10, 19, 12);
      MSXRwaSpotSession? parseState(String state) => MSXRwaSpotSession.parse({
            'symbolId': 7,
            'state': state,
            'serverTime': now.millisecondsSinceEpoch,
            'sessions': <dynamic>[],
          }, receivedAtMillis: now.millisecondsSinceEpoch);

      expect(isRwaFuturesSessionClosed(parseState('CLOSED'), now), isTrue);
      expect(isRwaFuturesSessionClosed(parseState('HALTED'), now), isTrue);
      expect(isRwaFuturesSessionClosed(parseState('REGULAR'), now), isFalse);
      expect(isRwaFuturesSessionClosed(null, now), isFalse);
    });

    test('hides delivery countdown only for RWA futures', () {
      expect(
        shouldShowFuturesDeliveryCountdown(MSXKlineMarketType.rwaFutures),
        isFalse,
      );
      expect(
        shouldShowFuturesDeliveryCountdown(MSXKlineMarketType.deUType),
        isTrue,
      );
      expect(
        shouldShowFuturesDeliveryCountdown(MSXKlineMarketType.deCType),
        isTrue,
      );
    });

    test('maps RWA API namespace to U-based contract semantics', () {
      expect(
          MSXKlineMarketType.isUFuturesApiType(
              MSXKlineMarketType.rwaFutures.futuresTypeApi()),
          isTrue);
      expect(
          MSXKlineMarketType.isUFuturesApiType(
              MSXKlineMarketType.cType.futuresTypeApi()),
          isFalse);
    });

    test('does not apply the BTC fallback to an empty RWA symbol', () async {
      final repository =
          MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures);

      expect(await repository.ticker(symbol: ''), isNull);
      expect(await repository.symbolIndexPrice(symbol: ''), isNull);
      expect(await repository.symbolTicker(symbol: ''), isNull);
    });

    test('trade and market RWA contracts reuse the configuration repository', () async {
      final tradeSource =
          File('lib/msx_home_futures/msx_futures_page_list.dart')
              .readAsStringSync();
      final marketSource = File(
        'lib/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart',
      ).readAsStringSync();

      expect(
        tradeSource,
        contains('MSXFuturesMarketDataRepository.instance\n'
            '            .load(widget.coinType, refresh: noCache)'),
      );
      expect(marketSource,
          contains('configRepository ?? MSXFuturesMarketDataRepository.instance'));
      // 通过真实行情源验证共享目录行为：有效交易快照不重复请求，显式刷新更新两端。
      var calls = 0;
      final repository = MSXFuturesMarketDataRepository(loader: (market) async {
        expect(market, MSXKlineMarketType.rwaFutures);
        calls++;
        return [MSXFuturesSymbolModel.fromMap({
          'symbol': 'aapl_usdt',
          'pricePrecision': calls,
        })];
      });
      final trade = await repository.load(MSXKlineMarketType.rwaFutures);
      final source = MSXRwaFuturesHttpMarketSource(configRepository: repository);
      expect((await source.fetchSymbols()).single, same(trade.single));
      expect(calls, 1);
      final refreshed = await source.fetchSymbols(refresh: true);
      expect(calls, 2);
      expect(refreshed.single.pricePrecision, 2);
      expect((await repository.load(MSXKlineMarketType.rwaFutures)).single,
          same(refreshed.single));
      expect(calls, 2);
    });

    test('RWA quote requests select the RWA dataset on the U market API', () {
      expect(
        futuresMarketAssetTypeParams(MSXKlineMarketType.rwaFutures),
        {'assetType': 'rwa'},
      );
      expect(futuresMarketAssetTypeParams(MSXKlineMarketType.uType), isEmpty);
    });

    test(
        'RWA drawer uses the market list source and includes RWA contract types',
        () {
      final drawerSource =
          File('lib/msx_home_futures/msx_futures_drawer_widget.dart')
              .readAsStringSync();
      expect(
        drawerSource,
        contains('MSXRwaFuturesHttpMarketSource().fetchSymbols()'),
      );

      final rwaSymbol = MSXFuturesSymbolModel.fromMap({
        'contractType': 'RWA',
        'isDisplay': true,
      });
      final hiddenRwaSymbol = MSXFuturesSymbolModel.fromMap({
        'contractType': 'RWA',
        'isDisplay': false,
      });
      final perpetualSymbol = MSXFuturesSymbolModel.fromMap({
        'contractType': 'PERPETUAL',
        'isDisplay': true,
      });

      expect(
        isFuturesDrawerPrimarySymbol(MSXKlineMarketType.rwaFutures, rwaSymbol),
        isTrue,
      );
      expect(
        isFuturesDrawerPrimarySymbol(
            MSXKlineMarketType.rwaFutures, hiddenRwaSymbol),
        isFalse,
      );
      expect(
        isFuturesDrawerPrimarySymbol(MSXKlineMarketType.uType, perpetualSymbol),
        isTrue,
      );
      expect(
        isFuturesDrawerPrimarySymbol(MSXKlineMarketType.uType, rwaSymbol),
        isFalse,
      );
    });

    test('RWA pair selection keeps the RWA trade market type', () {
      final symbol = MSXFuturesSymbolModel.fromMap({'symbol': 'nvda_usdt'});
      final selection = MSXFuturesPairSelection.rwa(symbol);
      final drawerSource = File(
              'lib/msx_market/msx_module/msx_future/msx_ui/msx_future_drawer_page.dart')
          .readAsStringSync();

      expect(selection.marketType, MSXKlineMarketType.rwaFutures);
      expect(selection.symbolModel.symbol, 'nvda_usdt');
      expect(drawerSource, contains('MSXRwaFuturesQuotaPage('));
      expect(drawerSource, contains('MSXRwaFuturesDrawerSearch('));
      expect(
          drawerSource, contains('MSXFuturesPairSelection.rwa(symbolModel)'));
    });

    test('preserves instrumentId in symbol and position model maps', () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'nvda_usdt',
        'instrumentId': 'instrument-123',
        'stockType': 1,
      });
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': 'nvda_usdt',
        'instrumentId': 'instrument-123',
        'stockType': '1',
      });

      expect(symbol.toMap()['instrumentId'], 'instrument-123');
      expect(symbol.toMap()['stockType'], 1);
      expect(position.toMap()['instrumentId'], 'instrument-123');
      expect(position.toMap()['stockType'], 1);
    });

    test('uses named stock and contract types for numeric API fields', () {
      expect(MSXStockType.rwa.apiValue, 1);
      expect(MSXStockType.crypto.apiValue, 5);
      expect(MSXStockType.fromApiValue('5'), MSXStockType.crypto);
      expect(MSXStockType.fromApiValue(99), isNull);
      expect(buildRwaContractTypeParams(stockType: MSXStockType.rwa), {
        'coType': 1,
        'stockType': 1,
      });
    });

    test('uses the documented RWA trade route and preserves other markets', () {
      expect(
        futuresTradePath(MSXKlineMarketType.rwaFutures),
        '/ex/future-u/trade/rwa',
      );
      expect(
        futuresOrderCreatePath(MSXKlineMarketType.rwaFutures),
        '/ex/future-u/trade/rwa/order/create',
      );
      expect(
        futuresOrderCreatePath(MSXKlineMarketType.uType),
        '/ex/future-u/trade/order/create',
      );
      expect(
        futuresOrderCreatePath(MSXKlineMarketType.cType),
        '/ex/future-c/trade/order/create',
      );
    });

    test('marks only RWA single-position close orders as reduce-only', () {
      expect(futuresCloseReduceOnly(MSXKlineMarketType.rwaFutures), 'true');
      expect(futuresCloseReduceOnly(MSXKlineMarketType.uType), isNull);
      expect(futuresCloseReduceOnly(MSXKlineMarketType.cType), isNull);
    });

    test('RWA create-order payload omits non-RWA contract fields', () {
      final rwaParams = buildFuturesOrderCreateParams(
        type: MSXKlineMarketType.rwaFutures,
        symbol: 'nvda_usdt',
        orderSide: 'SELL',
        orderType: 'MARKET',
        origQty: '3',
        positionSide: 'LONG',
        timeInForce: 'IOC',
        specId: 'coupon-1',
        welfareClose: 'true',
        isFastClose: 'true',
        reduceOnly: 'true',
        stopPLParams: const {
          'sourceType': '1001',
          'instrumentId': 'instrument-1',
          'triggerStopPrice': '100',
        },
      );

      expect(rwaParams, {
        'symbol': 'nvda_usdt',
        'orderSide': 'SELL',
        'orderType': 'MARKET',
        'origQty': '3',
        'positionSide': 'LONG',
        'timeInForce': 'IOC',
        'reduceOnly': 'true',
        'triggerStopPrice': '100',
      });
      expect(rwaParams.containsKey('specId'), isFalse);
      expect(rwaParams.containsKey('welfareClose'), isFalse);
      expect(rwaParams.containsKey('sourceType'), isFalse);
      expect(rwaParams.containsKey('assetType'), isFalse);
      expect(rwaParams.containsKey('instrumentId'), isFalse);
      expect(rwaParams.containsKey('stockType'), isFalse);
      expect(rwaParams.containsKey('coType'), isFalse);
      expect(rwaParams['triggerStopPrice'], '100');
    });

    test('non-RWA create-order payload retains existing fast-close fields', () {
      final params = buildFuturesOrderCreateParams(
        type: MSXKlineMarketType.uType,
        symbol: 'btc_usdt',
        orderSide: 'SELL',
        orderType: 'MARKET',
        origQty: '1',
        positionSide: 'LONG',
        timeInForce: 'IOC',
        specId: 'coupon-1',
        welfareClose: 'true',
        isFastClose: 'true',
      );

      expect(params['specId'], 'coupon-1');
      expect(params['welfareClose'], 'true');
      expect(params['sourceType'], '1001');
    });

    test('pair selection retains the target market type', () {
      final selection = MSXFuturesPairSelection(
        marketType: MSXKlineMarketType.rwaFutures,
        symbolModel: MSXFuturesSymbolModel.fromMap({'symbol': 'nvda_usdt'}),
      );

      expect(selection.marketType, MSXKlineMarketType.rwaFutures);
      expect(selection.symbolModel.symbol, 'nvda_usdt');
    });

    test('defaults to the first RWA symbol when no saved choice exists', () {
      final symbols = [
        MSXFuturesSymbolModel.fromMap(
            {'symbol': 'nvda_usdt', 'isDisplay': true}),
        MSXFuturesSymbolModel.fromMap(
            {'symbol': 'tsla_usdt', 'isDisplay': true}),
      ];

      expect(selectDefaultRwaFuturesSymbol(symbols)?.symbol, 'nvda_usdt');
      expect(selectDefaultRwaFuturesSymbol([]), isNull);
    });

    // 隐藏的接口首项和历史选择均不可作为默认币对；可展示缓存仍优先恢复。
    test('RWA default skips hidden entries and hidden cached symbols', () {
      final symbols = [
        MSXFuturesSymbolModel.fromMap(
            {'symbol': 'aapl_usdt', 'isDisplay': false}),
        MSXFuturesSymbolModel.fromMap(
            {'symbol': 'spcx_usdt', 'isDisplay': true}),
        MSXFuturesSymbolModel.fromMap(
            {'symbol': 'nvda_usdt', 'isDisplay': true}),
      ];
      expect(selectDefaultRwaFuturesSymbol(symbols)?.symbol, 'spcx_usdt');
      expect(
          selectDefaultRwaFuturesSymbol(symbols, cachedSymbol: 'aapl_usdt')
              ?.symbol,
          'spcx_usdt');
      expect(
          selectDefaultRwaFuturesSymbol(symbols, cachedSymbol: 'missing')
              ?.symbol,
          'spcx_usdt');
      expect(
          selectDefaultRwaFuturesSymbol(symbols, cachedSymbol: 'nvda_usdt')
              ?.symbol,
          'nvda_usdt');
      expect(
          selectDefaultRwaFuturesSymbol([symbols.first],
              cachedSymbol: 'aapl_usdt'),
          isNull);
      expect(
          selectDefaultRwaFuturesSymbol([
            MSXFuturesSymbolModel.fromMap({'symbol': 'missing_display_usdt'}),
          ]),
          isNull);
    });

    test('does not use BTC as the RWA empty-symbol fallback', () {
      expect(futuresSymbolFallbackText(isRwa: true), '--');
      expect(futuresSymbolFallbackText(isRwa: false), 'BTC/USDT');
    });
  });
}
