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
  MSXFuturesTickersRepo({required this.type, super.delegate});

  final MSXKlineMarketType type;

  @override
  void _removeTickersFollow() {
    type.wsManager().removeChannel(FuturesTopic(FuturesEvent.tickers));
    type.wsManager().removeListener(this);
  }

  @override
  void _addTickersFollow() {
    type.wsManager().addChannel(FuturesTopic(FuturesEvent.tickers));
    type.wsManager().addListener(this);
  }

  @override
  void didReceiveFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list) {
    var returnList = list.map((e) => e.toTickerModel()).toList();
    MSXFuturesTickersCacheManager.tickersUpdate(type: type, data: list);
    delegate?.didReceiveFuturesTickersData(returnList, type);
  }
}

class MSXSpotTickersRepos extends MSXTickersRepo with SpotPublicListener {
  MSXSpotTickersRepos({super.delegate});

  @override
  void _removeTickersFollow() {
    SpotPublicWsManager()
        .removeChannel(SpotPublicTopic(SpotPublicEvent.tickers));
    SpotPublicWsManager().removeListener(this);
  }

  @override
  void _addTickersFollow() {
    SpotPublicWsManager().addChannel(SpotPublicTopic(SpotPublicEvent.tickers));
    SpotPublicWsManager().addListener(this);
  }

  @override
  void didReceiveTickersData(
      SpotPublicWsManager manager, List<MSXSpotTicker24h> list) {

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
