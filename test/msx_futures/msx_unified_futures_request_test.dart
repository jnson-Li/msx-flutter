import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_position_scope.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ordinary = MSXKlineMarketType.uType;
  const rwa = MSXKlineMarketType.rwaFutures;
  const demo = MSXKlineMarketType.simUType;
  late List<RequestOptions> requests;
  late MSXRequest client;
  late Map<String, Object?>? conditionalOrderResponse;
  late List<Map<String, Object>>? orderHistoryRows;

  setUp(() {
    const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(connectivity, (_) async => ['wifi']);
    addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));
    requests = [];
    conditionalOrderResponse = null;
    orderHistoryRows = null;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        final path = options.uri.path;
        Object? result = true;
        if (path.endsWith('/entrust/create-plan') ||
            path.endsWith('/entrust/create-track')) {
          if (conditionalOrderResponse != null) {
            handler.resolve(Response(
              requestOptions: options,
              statusCode: 200,
              data: conditionalOrderResponse,
            ));
            return;
          }
        } else if (path.endsWith('/position/list')) {
          result = [
            {
              'symbol': 'btc_usdt',
              'positionSize': '2',
              'positionSide': 'LONG',
              'assetType': 0
            },
            {
              'symbol': 'aapl_usdt',
              'positionSize': '3',
              'positionSide': 'SHORT',
              'assetType': 1
            },
          ];
        } else if (path.endsWith('/position/adl')) {
          result = [];
        } else if (options.method == 'GET' &&
            !path.contains('/user/setting/')) {
          result = {
            'items': orderHistoryRows ?? [],
            if (path.endsWith('/order/list-history')) 'hasNext': true,
          };
        }
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': result},
        ));
      }));
    addTearDown(dio.close);
    client = MSXRequest.forTesting(dio, host: 'fixture.invalid');
  });

  MSXFuturesRepository repository(MSXKlineMarketType market) =>
      MSXFuturesRepository(type: market, positionOrderRequest: client);

  test('合约下单使用统一路径和原始张数，不传 assetType', () async {
    final adapter = _OrderWireAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final wireClient = MSXRequest.forTesting(dio, host: 'fixture.invalid');
    Future<void> submit(
      MSXKlineMarketType market, {
      String orderType = 'MARKET',
      String orderSide = 'BUY',
      String positionSide = 'LONG',
      String origQty = '1000',
    }) async {
      await MSXFuturesRepository(
        type: market,
        positionOrderRequest: wireClient,
        orderWebSocketStatus: () => 'fixture',
      ).createOrder(
        symbol: market == rwa ? 'googl_usdt' : 'btc_usdt',
        orderSide: orderSide,
        orderType: orderType,
        origQty: origQty,
        positionSide: positionSide,
        timeInForce: orderType == 'MARKET' ? 'IOC' : 'GTC',
        price: '276.39',
      );
    }

    await submit(rwa);
    await submit(ordinary);
    await submit(rwa, orderType: 'LIMIT');
    await submit(rwa, positionSide: 'SHORT');
    await submit(rwa, orderSide: 'SELL', positionSide: 'SHORT');
    await expectLater(submit(rwa, origQty: '0'), throwsFormatException);

    expect(adapter.requests, hasLength(5));
    expect(adapter.requests.first.uri.path, '/ex/future-u/trade/order/create');
    expect(adapter.requests.first.contentType, startsWith('application/json'));
    expect(adapter.bodies.first, containsPair('symbol', 'googl_usdt'));
    expect(adapter.bodies.first, isNot(contains('assetType')));
    expect(adapter.bodies.map((body) => body['origQty']), everyElement('1000'));
    expect(adapter.requests.map((request) => request.uri.queryParameters),
        everyElement(isEmpty));
  });

  for (final market in [ordinary, rwa]) {
    test('${market.name} 计划和跟踪委托按原约定使用业务成功码', () async {
      final api = repository(market);
      final submitters = <Future<bool?> Function()>[
        () => api.createPlanOrder(
              symbol: 'fixture_usdt',
              entrustType: 'STOP_MARKET',
              orderSide: 'BUY',
              origQty: '2',
              positionSide: 'LONG',
              timeInForce: 'IOC',
              stopPrice: '100',
              triggerPriceType: 'MARK_PRICE',
            ),
        () => api.createTrackOrder(
              symbol: 'fixture_usdt',
              callback: 'FIXED',
              orderSide: 'BUY',
              origQty: '3',
              positionSide: 'LONG',
              positionType: 'CROSSED',
              triggerPriceType: 'MARK_PRICE',
              callbackVal: '1',
            ),
      ];
      for (final submit in submitters) {
        for (final response in <Map<String, Object?>>[
          {'rc': 0, 'result': true},
          {'code': 200, 'data': '675523314711933504'},
          {'code': 0, 'data': null},
          {'rc': 0, 'result': false},
        ]) {
          conditionalOrderResponse = response;
          expect(await submit(), isTrue, reason: 'response: $response');
        }
        conditionalOrderResponse = {'rc': 1, 'mc': 'ORDER_008', 'ma': <String>[]};
        await expectLater(submit(), throwsA(isA<MSXJCBizError>()));
      }
      expect(requests, hasLength(10));
    });
  }

  for (final market in [ordinary, rwa]) {
    test('${market.name} 持仓和 ADL 请求共用账号且不带品种筛选', () async {
      final api = repository(market);
      final positions = await api.allPositionList();
      expect(positions.map((p) => p.assetType), [0, 1]);
      expect((await api.positionList(symbol: 'aapl_usdt'))!.length, 2);
      await api.getPositionAdl(symbol: 'aapl_usdt');
      expect(requests.map((r) => r.uri.path), [
        '/ex/future-u/trade/position/list',
        '/ex/future-u/trade/position/list',
        '/ex/future-u/trade/position/adl',
      ]);
      expect(requests.every((r) => !r.queryParameters.containsKey('assetType')),
          isTrue);
      expect(requests[1].queryParameters['symbol'], 'aapl_usdt');
    });
  }

  for (final market in [ordinary, rwa, demo]) {
    test('${market.name} 四类当前委托使用统一查询并保留部分成交订单', () async {
      final api = repository(market);
      orderHistoryRows = [
        {'id': 1, 'symbol': 'btc_usdt', 'assetType': 0, 'state': 'NEW'},
        {
          'id': 2,
          'symbol': 'msf_usdt',
          'assetType': 1,
          'state': 'PARTIALLY_FILLED',
          'origQty': '8',
          'executedQty': '3',
        },
        {'id': 3, 'symbol': 'aapl_usdt'},
      ];
      final lists = [
        await api.entrustList(state: 'UNFINISHED', type: 'ORDER'),
        await api.entrustList(state: 'UNFINISHED', type: 'ENTRUST'),
        await api.stopProfitLossList(state: 'UNFINISHED'),
        await api.trackList(state: 'UNFINISHED'),
      ];

      final prefix = '/ex/${market.futuresTypeApi()}/trade';
      expect(requests.map((request) => request.uri.path), [
        '$prefix/order-entrust/list',
        '$prefix/order-entrust/list',
        '$prefix/entrust/profit-list',
        '$prefix/entrust/track-list',
      ]);
      expect(requests.take(2).map((r) => r.queryParameters['type']),
          ['ORDER', 'ENTRUST']);
      for (final request in requests) {
        expect(request.queryParameters, isNot(contains('assetType')));
        expect(request.queryParameters, isNot(contains('symbol')));
        expect(request.queryParameters['state'], 'UNFINISHED');
      }
      for (final orders in lists) {
        expect(orders.map((order) => order.assetType), [0, 1, null]);
        final partial = orders.singleWhere((order) => order.symbol == 'msf_usdt');
        expect(partial.state, 'PARTIALLY_FILLED');
        expect(partial.origQty, '8');
        expect(partial.executedQty, '3');
        expect(partial.needRemove, isFalse);
      }
    });
  }

  for (final market in [ordinary, rwa, demo]) {
    test('${market.name} 历史与成交查询统一账户', () async {
      final api = repository(market);
      final historyRows = [
        {'id': '1', 'symbol': 'btc_usdt', 'assetType': 0, 'quantity': '2'},
        {'id': '2', 'symbol': 'aapl_usdt', 'assetType': 1, 'quantity': '3'},
      ];
      orderHistoryRows = historyRows;
      bool? hasNext;
      final liquidations = await api.entrustListHistory(
        state: 'HISTORY',
        startTime: 1,
        endTime: 2,
        forceClose: true,
        lastId: 5,
        onForceCloseHasNext: (value) => hasNext = value,
      );
      expect(liquidations.map((order) => order.assetType), [0, 1]);
      expect(hasNext, isTrue);
      expect(requests.last.queryParameters['id'], 5);
      expect(requests.last.queryParameters['direction'], 'NEXT');
      final chartOrders = await api.orderEntrustList(
          symbol: 'aapl_usdt', state: 'HISTORY', page: 2);
      expect(chartOrders?.items?.map((order) => order?.assetType), [0, 1]);
      expect(requests.last.queryParameters['symbol'], 'aapl_usdt');
      expect(requests.last.queryParameters['page'], 2);
      // K 线分页模型的成交量使用整数，订单详情模型接收十进制字符串。
      orderHistoryRows = [
        {'symbol': 'btc_usdt', 'quantity': 2},
        {'symbol': 'aapl_usdt', 'quantity': 3},
      ];
      final trades = await api.tradeList(page: 2);
      expect(trades?.items?.map((trade) => trade?.symbol),
          ['btc_usdt', 'aapl_usdt']);
      expect(trades?.items?.map((trade) => trade?.quantity), [2, 3]);
      orderHistoryRows = historyRows;
      final tradeHistory = await api.tradeListHistory(orderId: null, page: 2);
      expect(tradeHistory.map((trade) => trade.quantity), ['2', '3']);
      expect(requests.last.queryParameters['page'], 2);
      await api.tradeListHistory(orderId: 7, page: 1);
      expect(requests.last.queryParameters['orderId'], 7);
      final prefix = '/ex/${market.futuresTypeApi()}/trade';
      expect(requests.map((r) => r.uri.path), [
        '$prefix/order/list-history',
        '$prefix/order-entrust/list',
        '$prefix/order/trade-list',
        '$prefix/order/trade-list',
        '$prefix/order/trade-list',
      ]);
      for (final request in requests) {
        expect(request.queryParameters, isNot(contains('assetType')));
      }
    });
  }

  test('全平覆盖普通和 RWA，不发送任何范围参数', () async {
    for (final market in [ordinary, rwa]) {
      await repository(market).closeAllPositions();
    }
    for (final request in requests) {
      expect(request.uri.path, '/ex/future-u/trade/position/close-all');
      expect(request.queryParameters, isEmpty);
      expect(request.data, isNull);
    }
  });

  for (final market in [ordinary, rwa]) {
    test('${market.name} 交易记录统一查询并保留分页、行品种及币对',
        () async {
      final api = repository(market);
      orderHistoryRows = [
        {'id': 1, 'symbol': 'btc_usdt', 'assetType': 0},
        {'id': 2, 'symbol': 'aapl_usdt', 'assetType': 1},
        {'id': 3, 'symbol': 'msft_usdt'},
      ];
      for (final state in ['UNFINISHED', 'HISTORY']) {
        final orders = await api.entrustListHistory(
          state: state, startTime: 1, endTime: 2, page: 2,
        );
        expect(orders.map((order) => order.assetType), [0, 1, null]);
        expect(requests.last.queryParameters['page'], 2);
      }
      final protected = await api.stopProfitLossListHistory(
        state: 'HISTORY', isPredict: false, isDelivery: false,
        startTime: 1, endTime: 2, page: 2,
      );
      expect(protected.map((order) => order.assetType), [0, 1, null]);
      final tracking = await api.currentTrackListHistory(
        state: 'UNFINISHED', page: 2,
      );
      expect(tracking.map((order) => order.assetType), [0, 1, null]);
      expect(requests.last.queryParameters['page'], 2);
      await api.planListHistory(
        direction: 'NEXT', id: 'plan-2',
      );
      expect(requests.last.queryParameters['id'], 'plan-2');
      await api.trackListHistory(
        direction: 'NEXT', id: 'track-2', symbol: 'aapl_usdt',
      );
      expect(requests.last.queryParameters['id'], 'track-2');
      expect(requests.last.queryParameters['symbol'], 'aapl_usdt');
      for (final request in requests) {
        expect(request.queryParameters, isNot(contains('assetType')));
      }
    });
  }

  for (final entry in {ordinary: 0, rwa: 1, demo: null}.entries) {
    test('${entry.key.name} 条件委托分页及历史查询使用账户范围', () async {
      final api = repository(entry.key);
      await api.currentTrackListHistory(state: 'UNFINISHED');
      await api.stopProfitLossListHistory(
        state: 'HISTORY', isPredict: true, isDelivery: true,
        startTime: 1, endTime: 2,
      );
      await api.planListHistory(direction: 'NEXT', id: 'plan-2');
      await api.trackListHistory(direction: 'NEXT', id: 'track-2');
      final prefix = '/ex/${entry.key.futuresTypeApi()}/trade/entrust';
      expect(requests.map((request) => request.uri.path), [
        '$prefix/track-list',
        '$prefix/profit-list',
        '$prefix/plan-list-history',
        '$prefix/track-list-history',
      ]);
      for (final request in requests) {
        expect(request.queryParameters, isNot(contains('assetType')));
      }
      expect(requests[2].queryParameters['id'], 'plan-2');
      expect(requests[3].queryParameters['id'], 'track-2');
    });
  }

  test('RWA 计划、追踪、止盈止损单笔写请求复用统一路径和原业务字段', () async {
    final api = repository(rwa);
    const symbol = 'aapl_usdt';
    const stopFields = {'profitStopPrice': '125'};
    await api.createPlanOrder(
      symbol: symbol, entrustType: 'LIMIT', orderSide: 'BUY',
      origQty: '2', positionSide: 'LONG', timeInForce: 'GTC',
      stopPrice: '100', triggerPriceType: 'MARK_PRICE',
    );
    await api.createTrackOrder(
      symbol: symbol, callback: 'FIXED', orderSide: 'BUY', origQty: '3',
      positionSide: 'LONG', positionType: 'CROSSED',
      triggerPriceType: 'MARK_PRICE', callbackVal: '1',
    );
    await api.createStopProfitLoss(
      symbol: symbol, origQty: '4', positionSide: 'LONG',
      triggerPriceType: 'MARK_PRICE', closeType: 'FIXED', stopPLParams: stopFields,
    );
    await api.updateStopProfitLoss(
      profitId: 'profit-1', origQty: '4', closeType: 'FIXED', stopPLParams: stopFields,
    );
    await api.cancelTrack(trackId: 'track-1');
    await api.cancelStopPL(profitId: 'profit-1');
    await api.cancelProfitStopPL(symbol: symbol, positionSide: 'LONG', closeType: 'FIXED');

    const prefix = '/ex/future-u/trade/entrust';
    expect(requests.map((request) => request.uri.path), [
      '$prefix/create-plan',
      '$prefix/create-track',
      '$prefix/create-profit',
      '$prefix/update-profit-stop',
      '$prefix/cancel-track',
      '$prefix/cancel-profit-stop',
      '$prefix/batch/cancel-profit-stop',
    ]);
    for (final request in requests) {
      expect(request.method, 'POST');
      expect(request.queryParameters, isEmpty);
      expect((request.data as Map).containsKey('assetType'), isFalse);
    }
    expect(requests.take(3).map((r) => r.data['symbol']), [symbol, symbol, symbol]);
    expect(requests.take(3).map((r) => '${r.data['origQty']}'), ['2', '3', '4']);
    expect(requests[3].data['profitId'], 'profit-1');
    expect(requests[4].data, {'trackId': 'track-1'});
    expect(requests[5].data, {'profitId': 'profit-1'});
    expect(requests.last.data, {'symbol': symbol, 'positionSide': 'LONG', 'closeType': 'FIXED'});
  });

  for (final market in [ordinary, rwa, demo]) {
    test('${market.name} 全撤按账户执行，分类方法使用相同的请求范围', () async {
      final api = repository(market);
      expect(await api.cancelAllOrdersAndEntrusts(), {
        MSXFuturesEntrustTabType.limit: true,
        MSXFuturesEntrustTabType.plan: true,
        MSXFuturesEntrustTabType.tracking: true,
        MSXFuturesEntrustTabType.stopPL: true,
      });
      await api.cancelAllEntrust();
      await api.cancelAllPlanEntrust();
      await api.cancelAllTrack();
      await api.cancelAllStopPL();
      final prefix = '/ex/${market.futuresTypeApi()}/trade';
      final paths = [
        '$prefix/order/cancel-all',
        '$prefix/entrust/cancel-all-plan',
        '$prefix/entrust/cancel-all-track',
        '$prefix/entrust/cancel-all-profit-stop',
      ];
      expect(requests.take(4).map((r) => r.uri.path), unorderedEquals(paths));
      expect(requests.skip(4).map((r) => r.uri.path), paths);
      for (final request in requests) {
        expect(request.method, 'POST');
        expect(request.queryParameters, isEmpty);
        expect(request.data, market == demo
            ? {'isPredict': 'true', 'isDelivery': 'true'}
            : {'symbol': ''});
        expect(request.contentType, market == demo
            ? 'application/x-www-form-urlencoded; charset=utf-8'
            : 'application/json');
      }
    });
  }

  test('RWA 账单、ADL 历史与仓位接管查统一账户，沿用时间和游标', () async {
    final api = repository(rwa);
    await api.balanceBillsHistory(startTime: 1, endTime: 2, id: 'bill-1');
    await api.autoDeleverageHistory(
      startTime: 1, endTime: 2, symbol: 'aapl_usdt', id: 'adl-1',
    );
    await api.takerOverListHistory(direction: 'NEXT', id: 'taker-1');

    expect(requests.map((request) => request.uri.path), [
      '/ex/future-u/user/balance/bills',
      '/ex/future-u/user/auto-deleverage/history',
      '/ex/future-u/user/taker-over/list',
    ]);
    expect(requests.map((r) => r.queryParameters['id']), ['bill-1', 'adl-1', 'taker-1']);
    expect(requests.every((r) => !r.queryParameters.containsKey('assetType')), isTrue);
    expect(requests[1].queryParameters, {
      'symbol': 'aapl_usdt', 'startTime': '1', 'endTime': '2',
      'direction': 'NEXT', 'limit': kRequestSize, 'id': 'adl-1',
    });
  });

  test('RWA 偏好与通知复用统一账户，写入只传 enable', () async {
    final api = repository(rwa);
    expect(await api.getPriceProtection(), isTrue);
    expect(await api.postPriceProtection(enable: false), isTrue);
    expect(await api.getNotifyFundingRateClearing(), isTrue);
    expect(await api.postNotifyFundingRateClearing(enable: false), isTrue);
    expect(await api.getNotifyOrderExecution(), isTrue);
    expect(await api.postNotifyOrderExecution(enable: false), isTrue);
    expect(await api.getNotifyProfitTrigger(), isTrue);
    expect(await api.postNotifyProfitTrigger(enable: false), isTrue);
    const prefix = '/ex/future-u/user/user/setting';
    expect(requests.map((request) => request.uri.path), [
      '$prefix/price-protection',
      '$prefix/price-protection',
      '$prefix/notify/funding-rate-clearing',
      '$prefix/notify/funding-rate-clearing',
      '$prefix/notify/order-execution',
      '$prefix/notify/order-execution',
      '$prefix/notify/profit-trigger',
      '$prefix/notify/profit-trigger/update',
    ]);
    for (var index = 0; index < requests.length; index++) {
      final write = index.isOdd;
      expect(requests[index].method, write ? 'POST' : 'GET');
      expect(requests[index].queryParameters, write ? {'enable': false} : isEmpty);
    }
  });

  test('四条公开行情固定保留 RWA 路由', () {
    expect([
      msxRwaFuturesSessionPath,
      msxRwaFuturesContentPagePath,
      msxRwaFuturesContentDetailPath,
      msxRwaFuturesFinancialLatestPath,
    ], [
      '/ex/future-u/market/public/rwa/contract/session',
      '/ex/future-u/market/public/rwa/content/page',
      '/ex/future-u/market/public/rwa/content/detail',
      '/ex/future-u/market/public/rwa/financial/latest',
    ]);
  });

  test('识别实际持仓品种，WS 和旧快照保留兼容识别路径', () {
    const symbol = 'aapl_usdt';
    final ws = MSXFuturesPosition.fromJson({
      'symbol': symbol,
      'stockType': '1',
      'assetType': '1',
      'instrumentId': 'AAPL',
    });
    final position = MSXFuturesPositionModel.fromPosition(ws);
    expect(position.instrumentId, 'AAPL');
    expect(
        futuresPositionMarket(position,
            tab: ordinary, contains: (_, __) => false),
        rwa);
    final legacy = MSXFuturesPositionModel.fromMap({'symbol': symbol});
    expect(
        futuresPositionMarket(legacy,
            tab: rwa, contains: (m, _) => m == ordinary),
        ordinary);
    expect(futuresPositionMarket(legacy, tab: rwa, contains: (_, __) => true),
        isNull);
  });

}

class _OrderWireAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final bodies = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = await utf8.decoder.bind(requestStream!).join();
    bodies.add(jsonDecode(body) as Map<String, dynamic>);
    return ResponseBody.fromString(
      '{"rc":0,"result":true}',
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }

  @override
  void close({bool force = false}) {}
}
