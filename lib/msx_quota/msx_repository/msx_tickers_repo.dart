import 'dart:async';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';

import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

abstract class MSXTickersListener {
  void didReceiveTickersData(List<MSXTickerModel> data);

  ///合约的所有tickers
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type);
}

abstract class MSXTickersRepo {
  MSXTickersRepo({this.delegate});

  MSXTickersListener? delegate;

  ///开始订阅
  void startTickerFollow() {
    _addTickersFollow();
  }

  ///
  void _addTickersFollow();

  ///停止订阅
  void stopTickerFollow() {
    _removeTickersFollow();
  }

  ///
  void _removeTickersFollow();
}

class MSXFuturesTickersRepo extends MSXTickersRepo with FuturesListener {
  MSXFuturesTickersRepo({required this.type, super.delegate, this.scope});

  final MSXKlineMarketType type;
  StreamSubscription<List<MSXFuturesTicker>>? _cacheSubscription;

  MSXKlineMarketType get _cacheMarket =>
      scope == 'rwa' ? MSXKlineMarketType.rwaFutures : type;

  /// 为空时订阅普通合约 `tickers`。RWA 合约传 `rwa`，对应 `tickers@rwa`。
  final String? scope;

  FuturesTopic get _topic {
    final current = scope?.trim();
    if (current == null || current.isEmpty) {
      return FuturesTopic(FuturesEvent.tickers);
    }
    return FuturesTopic(FuturesEvent.tickers, args: [current]);
  }

  @override
  void _removeTickersFollow() {
    if (_cacheSubscription == null) return;
    _cacheSubscription?.cancel();
    _cacheSubscription = null;
    type.wsManager().removeChannel(_topic);
    type.wsManager().removeListener(this);
  }

  @override
  void _addTickersFollow() {
    // 所有列表从共享缓存接收 HTTP/WS 更新；每个页面仅管理自身订阅生命周期。
    // 重复启动不重复注册，关闭一个列表不会取消其他列表的缓存监听。
    if (_cacheSubscription != null) return;
    // 通用列表使用 MSXTickerModel，legacy() 面向旧合约模型；两者均复制已计算的涨跌幅。
    _cacheSubscription = MSXFuturesTickerStore.instance
        .watch(_cacheMarket).listen((rows) {
      delegate?.didReceiveFuturesTickersData(
          rows.map((row) => row.toTickerModel()
              ..symbol = MSXFuturesTickerStore.key(row.symbol)).toList(), type);
    });
    type.wsManager().addChannel(_topic);
    type.wsManager().addListener(this);
  }

  @override
  void didReceiveFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list) {
    if (!msxFuturesTickersEventMatches(subscriptionScope: scope, eventScope: null)) {
      return;
    }
    MSXFuturesTickersCacheManager.tickersUpdate(type: type, data: list);
  }

  @override
  void didReceiveScopedFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list, String scope) {
    if (!msxFuturesTickersEventMatches(
        subscriptionScope: this.scope, eventScope: scope)) {
      return;
    }
    // RWA 使用独立市场缓存，同时通知首页、行情页和交易弹层。
    MSXFuturesTickersCacheManager.tickersUpdate(
        type: _cacheMarket, data: list);
  }
}

/// 订阅范围和推送范围一致才消费。空范围表示原来的普通合约 `tickers`。
bool msxFuturesTickersEventMatches({
  required String? subscriptionScope,
  required String? eventScope,
}) {
  return (subscriptionScope ?? '') == (eventScope ?? '');
}

/// 订阅范围和推送范围一致才消费。空范围表示原来的币币 `tickers`。
bool msxSpotTickersEventMatches({
  required String? subscriptionScope,
  required String? eventScope,
}) {
  return (subscriptionScope ?? '') == (eventScope ?? '');
}

class MSXSpotTickersRepos extends MSXTickersRepo with SpotPublicListener {
  MSXSpotTickersRepos({super.delegate, this.scope});

  /// 为空时订阅币币 `tickers`。RWA 现货传 `rwa`，对应 `tickers@rwa`。
  final String? scope;

  SpotPublicTopic get _topic {
    final current = scope?.trim();
    if (current == null || current.isEmpty) {
      return SpotPublicTopic(SpotPublicEvent.tickers);
    }
    return SpotPublicTopic(SpotPublicEvent.tickers, args: [current]);
  }

  @override
  void _removeTickersFollow() {
    SpotPublicWsManager().removeChannel(_topic);
    SpotPublicWsManager().removeListener(this);
  }

  @override
  void _addTickersFollow() {
    SpotPublicWsManager().addChannel(_topic);
    SpotPublicWsManager().addListener(this);
  }

  @override
  void didReceiveTickersData(
      SpotPublicWsManager manager, List<MSXSpotTicker24h> list) {
    if (!msxSpotTickersEventMatches(subscriptionScope: scope, eventScope: null)) {
      return;
    }
    _publish(list);
  }

  @override
  void didReceiveScopedTickersData(
      SpotPublicWsManager manager, List<MSXSpotTicker24h> list, String scope) {
    if (!msxSpotTickersEventMatches(
        subscriptionScope: this.scope, eventScope: scope)) {
      return;
    }
    _publish(list);
  }

  /// 全量行情写入现货缓存，并交给当前列表。RWA 与币币共用这套模型。
  void _publish(List<MSXSpotTicker24h> list) {
    var returnList = list.map((e) => e.toTickerModel()).toList();
    MSXSpotTickerCacheManager.tickersUpdate(list);
    delegate?.didReceiveTickersData(returnList);
  }
}

/// 股票Tickers Repository
class MSXStocksTickersRepos extends MSXTickersRepo with StockPublicListener {
  MSXStocksTickersRepos({required super.delegate});

  @override
  void _addTickersFollow() {
    StockPublicWsManager().addListener(this);
    StockPublicWsManager().addChannel(StockPublicTopic(StockPublicEvent.tickers));
  }

  @override
  void _removeTickersFollow() {
    StockPublicWsManager().removeListener(this);
    StockPublicWsManager().removeChannel(StockPublicTopic(StockPublicEvent.tickers));
  }

  @override
  void startTickerFollow() {

  }

  @override
  void stopTickerFollow() {

  }

  @override
  void didReceiveTickersData(StockPublicWsManager manager, List<MSXStocksTicker24h> list) {
    // 将股票Ticker数据转换TickerModel
    final tickerModels = list.map((stockTicker) => MSXTickerModel(
      symbol: stockTicker.symbol,
      close: stockTicker.close,
      changeRate: stockTicker.changeRate,
      volume: stockTicker.volume,
    )).toList();

    delegate?.didReceiveTickersData(tickerModels);
  }
}
