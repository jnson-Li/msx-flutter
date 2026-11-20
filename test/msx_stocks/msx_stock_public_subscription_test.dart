import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

const _tickers = StockPublicTopic(StockPublicEvent.tickers);
const _aapl = 'aapl_usdj';

void main() {
  late _SocketFixture fixture;

  setUp(() => fixture = _SocketFixture());

  test('配置缺失或禁用时不初始化 Socket 或登记频道，显式启用后可订阅', () {
    for (final hideStock in [null, true]) {
      fixture.hideStock = hideStock;
      expect(fixture.manager.addChannel(_tickers), isFalse);
      fixture.manager.addChannels([_tickers]);
      fixture.manager.addChannelParam(
        {
          'method': 'subscribe',
          'params': [_tickers.key]
        },
        _tickers.key,
        isCache: false,
      );
      fixture.manager.removeChannel(_tickers);
      fixture.manager.streamHostChanged(null);
      expect(fixture.manager.channelList, isEmpty);
      expect(fixture.socketCreations, 0);
      expect(fixture.hostObservers, 0);
      expect(fixture.socket.methods, isEmpty);
    }

    fixture.hideStock = false;
    fixture.manager.removeChannel(_tickers);
    expect(fixture.socketCreations, 0);
    expect(fixture.manager.addChannel(_tickers), isTrue);
    expect(fixture.socketCreations, 1);
    expect(fixture.hostObservers, 1);
    expect(fixture.manager.channelList[_tickers.key]?.first, 1);
    expect(fixture.socket.methods, ['subscribe']);
  });

  test('两个调用方共用一个 Socket 和同一频道的订阅计数', () {
    fixture.hideStock = false;
    fixture.manager.addChannel(_tickers);
    fixture.manager.addChannels([_tickers]);
    expect(fixture.socketCreations, 1);
    expect(fixture.hostObservers, 1);
    expect(fixture.manager.channelList[_tickers.key]?.first, 2);
    expect(fixture.socket.methods, ['subscribe']);

    fixture.manager.removeChannel(_tickers);
    expect(fixture.manager.channelList[_tickers.key]?.first, 1);
    expect(fixture.socket.methods, ['subscribe']);
    fixture.manager.removeChannels([_tickers]);
    fixture.manager.removeChannel(_tickers);
    expect(fixture.manager.channelList, isEmpty);
    expect(fixture.socket.methods, ['subscribe', 'unsubscribe']);
  });

  test('空快照时仍订阅，网络恢复不会重复登记，连接恢复时补发一次', () async {
    final connectivity = StreamController<List<ConnectivityResult>>(sync: true);
    final controller = _TickerController(
      fixture.manager,
      () async => [],
      connectivity.stream,
    );
    addTearDown(connectivity.close);
    addTearDown(controller.onDelete);

    controller.updateMarketModel(MSXSpotMarketConfig(symbol: _aapl));
    controller.onInit();
    expect(fixture.manager.channelList, isEmpty);

    fixture.hideStock = false;
    connectivity.add([ConnectivityResult.wifi]);
    connectivity.add([ConnectivityResult.none]);
    connectivity.add([ConnectivityResult.mobile]);
    await controller.subscribeTickers();
    expect(fixture.manager.channelList[_tickers.key]?.first, 1);
    expect(fixture.socket.methods, ['subscribe']);

    fixture.socket.connected = true;
    fixture.manager.networkDidChanged(fixture.socket);
    expect(fixture.socket.methods, ['subscribe', 'subscribe']);
    fixture.manager.parseData({
      'event': 'tickers',
      'data': [
        {'s': _aapl, 'lp': '205.10'},
      ],
    });
    expect(controller.getMarketModel(_aapl).ticker.value?.close, '205.10');

    controller.onDelete();
    connectivity.add([ConnectivityResult.wifi]);
    expect(fixture.manager.channelList, isEmpty);
    expect(fixture.manager.listeners, isEmpty);
    expect(fixture.socket.methods, ['subscribe', 'subscribe', 'unsubscribe']);
  });

  test('HTTP 快照慢于实时行情时，只补齐缺失的价格', () async {
    fixture.hideStock = false;
    const msft = 'msft_usdj';
    final snapshot = Completer<List<MSXStocksTicker24h>>();
    final controller = MSXStocksDataController(
      tickerSocket: fixture.manager,
      fetchTickerSnapshot: () => snapshot.future,
    );
    addTearDown(controller.onDelete);
    controller.updateMarketModel(MSXSpotMarketConfig(symbol: _aapl));
    controller.updateMarketModel(MSXSpotMarketConfig(symbol: msft));

    final subscribed = controller.subscribeTickers();
    expect(fixture.manager.channelList[_tickers.key]?.first, 1);
    controller.didReceiveTickersData(fixture.manager, [
      MSXStocksTicker24h(symbol: _aapl, close: '205.10'),
    ]);
    snapshot.complete([
      MSXStocksTicker24h(symbol: _aapl, close: '204.90'),
      MSXStocksTicker24h(symbol: msft, close: '431.20'),
    ]);
    await subscribed;
    expect(controller.getMarketModel(_aapl).ticker.value?.close, '205.10');
    expect(controller.getMarketModel(msft).ticker.value?.close, '431.20');
  });

  test('HTTP 快照失败后可重试，期间保留已有的实时频道', () async {
    fixture.hideStock = false;
    var snapshotRequests = 0;
    final controller = MSXStocksDataController(
      tickerSocket: fixture.manager,
      fetchTickerSnapshot: () async {
        snapshotRequests++;
        if (snapshotRequests == 1) throw StateError('fixture');
        return [MSXStocksTicker24h(symbol: _aapl, close: '205.10')];
      },
    );
    addTearDown(controller.onDelete);
    controller.updateMarketModel(MSXSpotMarketConfig(symbol: _aapl));

    await controller.subscribeTickers();
    await controller.subscribeTickers();

    expect(snapshotRequests, 2);
    expect(fixture.manager.channelList[_tickers.key]?.first, 1);
    expect(fixture.socket.methods, ['subscribe']);
    expect(controller.getMarketModel(_aapl).ticker.value?.close, '205.10');
  });
}

class _SocketFixture {
  bool? hideStock;
  int socketCreations = 0;
  int hostObservers = 0;
  final socket = _FakeSocket();
  late final manager = StockPublicWsManager.forTesting(
    hideStock: () => hideStock,
    createSocket: (_) {
      socketCreations++;
      return socket;
    },
    observeHost: (_) => hostObservers++,
  );
}

class _FakeSocket implements JCWebSocket {
  bool connected = false;
  final methods = <String>[];

  @override
  bool isConnected() => connected;

  @override
  void request(String message) {
    final data = jsonDecode(message) as Map<String, dynamic>;
    methods.add(data['method'] as String);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 保留正式连接监听和订阅逻辑，隔离与本测试无关的渠道、交易对与自选请求。
class _TickerController extends MSXStocksDataController {
  _TickerController(
    StockPublicWsManager manager,
    Future<List<MSXStocksTicker24h>> Function() fetch,
    Stream<List<ConnectivityResult>> connectivity,
  ) : super(
          tickerSocket: manager,
          fetchTickerSnapshot: fetch,
          connectivityChanges: connectivity,
        );

  @override
  Future<void> initData() => subscribeTickers();
}
