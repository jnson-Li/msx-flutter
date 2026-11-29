import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager_v2.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

String? futuresFeeDeductionProductLine(MSXKlineMarketType market) {
  if (market == MSXKlineMarketType.rwaFutures) return 'RWA_FUTURES';
  const cryptoMarkets = {
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.deUType,
    MSXKlineMarketType.deCType,
  };
  return cryptoMarkets.contains(market) ? 'CRYPTO_FUTURES' : null;
}

abstract class MSXFuturesHomeListener {
  void didInvalidateFuturesFeeDeduction(String? productLine) {}

  void didReceiveRwaMarketState(Map<String, dynamic> data, String? symbol) {}
  /// 已订阅页面连接恢复后补 HTTP 快照。
  void didRestoreFuturesConnection() {}
  /// 成交记录
  void didReceiveFuturesTradeData(MSXFuturesTrade data, String symbol) {}

  /// ticker
  void didReceiveFuturesTickerData(MSXFuturesTickertModel data, String symbol) {}

  /// 所有 ticker
  void didReceiveFuturesTickersData(List<MSXFuturesTickertModel> list) {}

  /// 指数价格
  void didReceiveFuturesIndexPriceData(MSXFuturesPriceModel data, String symbol) {}

  /// 标记价格
  void didReceiveFuturesMarkPriceData(MSXFuturesPriceModel data, String symbol) {}

  /// 资金费率
  void didReceiveFuturesFundRateData(MSXFuturesFundRate data, String symbol) {}
}

class MSXFuturesHomeWSRepository with FuturesListener {
  @override
  void didReceiveFuturesRwaMarketStateData(
      FuturesWsManager manager, Map<String, dynamic> data, String? symbol) {
    if (type == MSXKlineMarketType.rwaFutures) {
      delegate?.didReceiveRwaMarketState(data, symbol);
    }
  }
  MSXFuturesHomeWSRepository({required this.type, required this.delegate}) {
    addListener();
  }

  final MSXKlineMarketType type;
  final MSXFuturesHomeListener? delegate;
  bool _listening = false;
  static final _feeStatusTopic = FuturesTopic(FuturesEvent.feeDeductionLineStatus);

  String? _lastFollowSymbol; // 上次订阅的交易对
  List<String>? _lastFollowPositionList; //上次订阅的仓位所有交易对;

  @override
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {
    if (isConnected && _lastFollowSymbol != null) {
      delegate?.didRestoreFuturesConnection();
      if (_listening && futuresFeeDeductionProductLine(type) != null) {
        delegate?.didInvalidateFuturesFeeDeduction(null);
      }
    }
  }

  /// 添加websocket监听者
  void addListener() {
    if (_listening) return;
    _listening = true;
    final manager = type.wsManager();
    manager.addListener(this);
    if (delegate != null && futuresFeeDeductionProductLine(type) != null) {
      manager.addChannel(_feeStatusTopic);
    }
  }

  void dispose() {
    final symbol = _lastFollowSymbol;
    if (symbol != null) stopSymbolFollow(symbol: symbol);
    final positions = _lastFollowPositionList;
    if (positions != null) stopAllPositionFollow(list: positions);
    removeListener();
  }

  /// 移除websocket监听者
  void removeListener() {
    if (!_listening) return;
    _listening = false;
    final manager = type.wsManager();
    manager.removeListener(this);
    if (delegate != null && futuresFeeDeductionProductLine(type) != null) {
      manager.removeChannel(_feeStatusTopic);
    }
  }

  @override
  void didReceiveFeeDeductionLineStatus(String productLine) {
    if (_listening && futuresFeeDeductionProductLine(type) == productLine) {
      delegate?.didInvalidateFuturesFeeDeduction(productLine);
    }
  }

  /// 当前选中交易对的订阅事件参数
  Map<String, dynamic> _symbolFollowParmas({
    required String symbol,
    required String method,
  }) {
    final tickerTopic = FuturesTopic(FuturesEvent.ticker, args: [symbol]);
    final markPriceTopic = FuturesTopic(FuturesEvent.markPrice, args: [symbol]);
    var topics = [
      FuturesTopic(FuturesEvent.trade, args: [symbol]),
      FuturesTopic(FuturesEvent.fundRate, args: [symbol]),
      tickerTopic,
      markPriceTopic,
      FuturesTopic(FuturesEvent.indexPrice, args: [symbol]),
    ];
    // 如果持仓订阅包含symbol, 不取消 ticker 和 markPrice
    if (method == "unsubscribe" && _lastFollowPositionList?.contains(symbol) == true) {
      topics.remove(tickerTopic);
      topics.remove(markPriceTopic);
    }
    Map<String, dynamic> symbolParams = {
      'method': method,
      'params': topics.map((e) => e.key).toList(),
    };
    return symbolParams;
  }

  /// 开始交易对订阅
  void startSymbolFollow({required String symbol}) {
    if (symbol.isEmpty || _lastFollowSymbol == symbol) {
      return;
    }
    // 取消上一次订阅
    if (_lastFollowSymbol != null) {
      stopSymbolFollow(symbol: _lastFollowSymbol!);
    }
    _lastFollowSymbol = symbol;
    final parmas = _symbolFollowParmas(symbol: symbol, method: "subscribe");
    final manager = type.wsManager();
    manager.addChannelParam(parmas, symbol);
    if (type == MSXKlineMarketType.rwaFutures) {
      manager.addChannel(FuturesTopic(FuturesEvent.rwaStatus, args: [symbol]));
    }
  }

  // 停止交易对订阅
  void stopSymbolFollow({required String symbol}) {
    if (_lastFollowSymbol != symbol) {
      return;
    }
    final parmas = _symbolFollowParmas(symbol: symbol, method: "unsubscribe");
    final manager = type.wsManager();
    manager.removeChannelParam(parmas, symbol);
    if (type == MSXKlineMarketType.rwaFutures) {
      manager.removeChannel(FuturesTopic(FuturesEvent.rwaStatus, args: [symbol]));
    }
    _lastFollowSymbol = null;
  }

  /// 开启所有持仓的订阅
  void startAllPositionFollow({required List<String> symbolList}) {
    // 持仓集合必须完全相等才复用订阅；平仓后移除旧币对，空仓也要释放订阅。
    // 与当前盘口共用的 ticker/mark_price 在取消持仓订阅时继续保留。
    final list = symbolList.map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty).toSet().toList();
    if (_lastFollowPositionList?.length == list.length &&
        _lastFollowPositionList!.toSet().containsAll(list)) {
      return;
    }
    // 取消上一次订阅
    if (_lastFollowPositionList != null) {
      stopAllPositionFollow(list: _lastFollowPositionList!);
    }
    if (list.isEmpty) return;
    type.wsManager().addChannel(FuturesTopic(FuturesEvent.tickers,
        args: type == MSXKlineMarketType.rwaFutures ? ['rwa'] : null));

    final tikcerParam = {
      'method': "subscribe",
      'params': list.map((e) => "ticker@$e").toList(),
    };
    final markPriceParam = {
      'method': "subscribe",
      'params': list.map((e) => "mark_price@$e").toList(),
    };
    // RWA 与普通 U 本位共用公开连接，持仓频道缓存必须按市场区分。
    type.wsManager().addChannelParam(tikcerParam, "${type.name}:positions_ticker");
    type.wsManager().addChannelParam(markPriceParam, "${type.name}:positions_mark_price");

    _lastFollowPositionList = list;
  }

  // 停止所有持仓的订阅
  void stopAllPositionFollow({required List<String> list}) {
    list = list.toSet().toList();
    if (list.isEmpty) {
      return;
    }
    type.wsManager().removeChannel(FuturesTopic(FuturesEvent.tickers,
        args: type == MSXKlineMarketType.rwaFutures ? ['rwa'] : null));
    final tikcerParam = {
      'method': "unsubscribe",
      'params': list.where((e) => e != _lastFollowSymbol)
          .map((e) => "ticker@$e").toList(),
    };
    final markPriceParam = {
      'method': "unsubscribe",
      'params': list.where((e) => e != _lastFollowSymbol)
          .map((e) => "mark_price@$e").toList(),
    };
    type.wsManager().removeChannelParam(tikcerParam, "${type.name}:positions_ticker");
    type.wsManager().removeChannelParam(markPriceParam, "${type.name}:positions_mark_price");
    _lastFollowPositionList = null;
  }

  /// 成交记录
  @override
  void didReceiveFuturesTradeData(FuturesWsManager manager, MSXFuturesTrade data, String symbol) {
    delegate?.didReceiveFuturesTradeData(data, symbol);
  }

  /// ticker
  @override
  void didReceiveFuturesTickerData(FuturesWsManager manager, MSXFuturesTicker data, String symbol) {
    // logger.i("didReceiveFuturesTickerData ${data.symbol}");
    final model = MSXFuturesTickertModel.fromTicker(data);
    delegate?.didReceiveFuturesTickerData(model, symbol);
  }

  /// 所有 ticker
  @override
  void didReceiveFuturesTickersData(FuturesWsManager manager, List<MSXFuturesTicker> list) {
    if (type == MSXKlineMarketType.rwaFutures) return;
    //logger.i("all-didReceiveFuturesTickersData count-${list.length} ${list.firstOrNull?.symbol}");
    final newList = list.map((e) => MSXFuturesTickertModel.fromTicker(e)).toList();
    delegate?.didReceiveFuturesTickersData(newList);
  }

  // RWA 全量行情只接收明确的 rwa 范围，避免普通合约全量数据进入 RWA 缓存。
  @override
  void didReceiveScopedFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list, String scope) {
    if (type != MSXKlineMarketType.rwaFutures ||
        !const {'rwa', '1'}.contains(scope)) {
      return;
    }
    delegate?.didReceiveFuturesTickersData(
        list.map(MSXFuturesTickertModel.fromTicker).toList());
  }

  /// 指数价格
  @override
  void didReceiveFuturesIndexPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
    // logger.i("didReceiveFuturesIndexPriceData ${data.symbol} ${data.price}");
    final model = MSXFuturesPriceModel.fromPrice(data).copyWith(type: MSXJCCoinSelectedPrice.INDEX);
    delegate?.didReceiveFuturesIndexPriceData(model, symbol);
  }

  /// 标记价格
  @override
  void didReceiveFuturesMarkPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
    // logger.i("didReceiveFuturesMarkPriceData ${data.symbol} ${data.price}");
    final model = MSXFuturesPriceModel.fromPrice(data).copyWith(type: MSXJCCoinSelectedPrice.MARK);
    delegate?.didReceiveFuturesMarkPriceData(model, symbol);
  }

  /// 资金费率
  @override
  void didReceiveFuturesFundRateData(
      FuturesWsManager manager, MSXFuturesFundRate data, String symbol) {
    delegate?.didReceiveFuturesFundRateData(data, symbol);
  }
}
