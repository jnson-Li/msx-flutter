import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';

/// 跟单市场行情监听[合约：标记价格]
abstract class MSXCopyTradeTickerRepository {
  MSXTickerListener? delegate;

  MSXCopyTradeTickerRepository({this.delegate});

  List<String> _symbols = [];

  /// 开始监听交易市场
  void startListen({required List<String> symbols}) {
    _symbols = symbols;
    _requestFullData().then((value) {
      _addFollow();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  Future<dynamic> _requestFullData();

  void _addFollow();

  /// 结束监听
  void stopListen() {
    _removeFollow();
    _symbols = [];
  }

  void _removeFollow();

  /// 获取最新价
  String? getTickerPrice(String symbol);

  /// 获取标价价格
  String? getMarkPrice(String symbol);
}

class MSXCopyTradeSpotTickerRepository extends MSXCopyTradeTickerRepository
    with SpotPublicListener {
  MSXCopyTradeSpotTickerRepository({super.delegate});

  final Map<String, MSXSpotTicker24h> _cacheTickerData = {};

  @override
  Future<dynamic> _requestFullData() async {
    final result = await MSXSpotRepository().ticker24h(symbols: _symbols);
    if (result != null) {
      _dataPush(list: result);
    }
    return;
  }

  @override
  void _addFollow() {
    SpotPublicWsManager().addChannel(SpotPublicTopic(SpotPublicEvent.tickers));
    SpotPublicWsManager().addListener(this);
  }

  @override
  void _removeFollow() {
    SpotPublicWsManager()
        .removeChannel(SpotPublicTopic(SpotPublicEvent.tickers));
    SpotPublicWsManager().removeListener(this);
  }

  /// 所有 ticker
  @override
  void didReceiveTickersData(
      SpotPublicWsManager manager, List<MSXSpotTicker24h> list) {
    _dataPush(list: list);
  }

  /// 推送数据
  void _dataPush({required List<MSXSpotTicker24h> list}) {
    Map<String, MSXSpotTicker24h> data = {};
    for (var value in list) {
      final symbol = value.symbol;
      if (symbol != null) {
        data[symbol] = value;
        _cacheTickerData[symbol] = value;
      }
    }
    for (var symbol in _symbols) {
      final model = data[symbol];
      if (model != null) {
        delegate?.didReceiveTickerData(model.toTickerModel());
      }
    }
  }

  @override
  String? getMarkPrice(String symbol) {
    return getTickerPrice(symbol);
  }

  @override
  String? getTickerPrice(String symbol) {
    return _cacheTickerData[symbol]?.close;
  }
}

class MSXCopyTradeFuturesTickerRepository extends MSXCopyTradeTickerRepository
    with FuturesListener {
  final MSXKlineMarketType _type = MSXKlineMarketType.uType;

  MSXCopyTradeFuturesTickerRepository({super.delegate});

  final Map<String, MSXFuturesTicker> _cacheTickerData = {};
  final Map<String, MSXFuturesMarkIndexPrice> _cacheMarkPriceData = {};

  @override
  Future<dynamic> _requestFullData() async {
    final result = await MSXFuturesRepository(type: _type).tickers();
    if (result != null) {
      _dataPush(list: result);
    }
    final marketPriceResult = await MSXFuturesRepository(type: _type).markPrice();
    if (marketPriceResult != null) {
      _markPriceDataPush(list: marketPriceResult);
    }
    return;
  }

  @override
  void _addFollow() {
    _type.wsManager().addChannel(FuturesTopic(FuturesEvent.tickers));
    final topics = _symbols
        .map((e) => FuturesTopic(FuturesEvent.markPrice, args: [e]))
        .toList();
    _type.wsManager().addChannels(topics);
    _type.wsManager().addListener(this);
  }

  @override
  void _removeFollow() {
    _type.wsManager().removeChannel(FuturesTopic(FuturesEvent.tickers));
    final topics = _symbols
        .map((e) => FuturesTopic(FuturesEvent.markPrice, args: [e]))
        .toList();
    _type.wsManager().removeChannels(topics);
    _type.wsManager().removeListener(this);
  }

  /// 所有 ticker
  @override
  void didReceiveFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list) {
    _dataPush(list: list);
  }

  /// 标记价格
  @override
  void didReceiveFuturesMarkPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
    _markPriceDataPush(list: [data]);
  }

  /// 推送数据
  void _dataPush({required List<MSXFuturesTicker> list}) {
    Map<String, MSXFuturesTicker> data = {};
    for (var value in list) {
      final symbol = value.symbol;
      if (symbol != null) {
        data[symbol] = value;
        _cacheTickerData[symbol] = value;
      }
    }
    for (var symbol in _symbols) {
      final model = data[symbol];
      if (model != null) {
        delegate?.didReceiveTickerData(model.toTickerModel());
      }
    }
  }

  /// 推送标记价格数据
  void _markPriceDataPush({required List<MSXFuturesMarkIndexPrice> list}) {
    Map<String, MSXFuturesMarkIndexPrice> data = {};
    for (var value in list) {
      final symbol = value.symbol;
      if (symbol != null) {
        data[symbol] = value;
        _cacheMarkPriceData[symbol] = value;
      }
    }
    for (var symbol in _symbols) {
      final model = data[symbol];
      if (model != null) {
        delegate?.didReceiveMarkIndexPriceData(model);
      }
    }
  }

  @override
  String? getMarkPrice(String symbol) {
    return _cacheMarkPriceData[symbol]?.price;
  }

  @override
  String? getTickerPrice(String symbol) {
    return _cacheTickerData[symbol]?.close;
  }
}
