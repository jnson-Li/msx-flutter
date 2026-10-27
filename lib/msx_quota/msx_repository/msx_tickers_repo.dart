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
    type.wsManager().removeChannel(_topic);
    type.wsManager().removeListener(this);
  }

  @override
  void _addTickersFollow() {
    type.wsManager().addChannel(_topic);
    type.wsManager().addListener(this);
  }

  @override
  void didReceiveFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list) {
    if (!msxFuturesTickersEventMatches(subscriptionScope: scope, eventScope: null)) {
      return;
    }
    var returnList = list.map((e) => e.toTickerModel()).toList();
    MSXFuturesTickersCacheManager.tickersUpdate(type: type, data: list);
    delegate?.didReceiveFuturesTickersData(returnList, type);
  }

  @override
  void didReceiveScopedFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list, String scope) {
    if (!msxFuturesTickersEventMatches(
        subscriptionScope: this.scope, eventScope: scope)) {
      return;
    }
    // RWA 行情只交给当前列表，不写入普通合约 ticker 缓存。
    final returnList = list.map((e) => e.toTickerModel()).toList();
    delegate?.didReceiveFuturesTickersData(returnList, type);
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
