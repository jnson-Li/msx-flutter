import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_global_state/msx_global_var.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';


abstract class MSXTickerListener {
  void didReceiveTickerData(MSXTickerModel data);

  /// 收到合约标记价格、指数价格更新
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data);
}

class MSXTickerModel {
  /// 交易对
  String? symbol;

  /// 价格变动百分比
  String? changeRate;

  /// 最早一笔
  String? open;

  /// 最低
  String? low;

  /// 最高
  String? high;

  /// 最后一笔
  String? close;

  /// 成交量
  String? quantity;

  /// 成交额
  String? volume;

  /// ticker 原始开盘价，不受时区开盘价缓存影响。
  String? rawOpen;

  /// 涨跌额
  String? changeValue;

  /// 交易时段代码，如 REGULAR。
  String? marketSession;

  /// 供应商事件时间，毫秒。
  int? eventTime;

  /// RWA ticker 附加字段。币币行情为空。
  MSXRwaTickerExtra? rwaExtra;

  MSXTickerModel(
      {this.symbol,
      this.changeRate,
      this.open,
      this.low,
      this.high,
      this.close,
      this.quantity,
      this.volume,
      this.rawOpen,
      this.changeValue,
      this.marketSession,
      this.eventTime,
      this.rwaExtra});

  ///获取乘以100后的显示的价格变动百分比
  String getCrValue() {
    if (changeRate == null) {
      return '0';
    }
    var value = Decimal.parse(changeRate!) * Decimal.parse('100');
    return value.toString().toDecimalString(minDigits: 2, scale: 2) ?? '0.00%';
  }

  MSXFuturesTicker toFuturesTicker() {
    return MSXFuturesTicker(
        symbol: symbol,
        changeRate: changeRate,
        open: open,
        low: low,
        high: high,
        close: close,
        quantity: quantity,
        volume: volume);
  }
}

abstract class MSXTickerRepository {
  MSXTickerRepository({this.delegate});

  MSXTickerListener? delegate;

  /// 上次订阅的市场
  String? _lastSymbol;
  bool _hasStop = false;
  /// 开始订阅
  void startTickerFollow({required String symbol}) {
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }
    _hasStop = false;
    _getData(symbol: symbol);
  }

  /// 停止订阅
  void stopTickerFollow() {
    _hasStop = true;
    if (_lastSymbol != null) {
      _removeFollow(symbol: _lastSymbol!);
    }
  }

  /// 请求行情
  void _getData({required String symbol}) {
    _getTicker(symbol: symbol).then((value) {
      _addFollow(symbol: symbol);
    }).onError((error, stackTrace) {});
  }

  Future<dynamic> _getTicker({required String symbol});

  /// 开始订阅
  void _addFollow({required String symbol}) {
    _lastSymbol = symbol;
    if (!_hasStop) {
      _addTickerFollow(symbol: symbol);
    }
  }

  void _addTickerFollow({required String symbol});

  /// 取消订阅
  void _removeFollow({required String symbol}) {
    _lastSymbol = null;
    _removeTickerFollow(symbol: symbol);
  }

  void _removeTickerFollow({required String symbol});
}

class MSXSpotTickerRepository extends MSXTickerRepository with SpotPublicListener {
  MSXSpotTickerRepository({
    super.delegate,
    this.product = MSXSpotProduct.spot,
    this.assetType,
  });

  final MSXSpotProduct product;

  /// 指定后，24 小时行情按资产类型查询。RWA 详情传 1。
  final int? assetType;

  @override
  Future<dynamic> _getTicker({required String symbol}) async {
    final result = await MSXSpotRepository(product: product).ticker24h(
      symbol: symbol,
      assetType: assetType,
    );
    if (result != null) {
      if (_lastSymbol != null && _lastSymbol != symbol) return;
      final ticker =
          result.firstOrNullWhere((element) => element.symbol == symbol);
      if (ticker != null) {
        delegate?.didReceiveTickerData(ticker.toTickerModel());
      }
    }
    return;
  }

  @override
  void _addTickerFollow({required String symbol}) {
    SpotPublicWsManager()
        .addChannel(SpotPublicTopic(SpotPublicEvent.ticker, args: [symbol]));
    SpotPublicWsManager().addListener(this);
  }

  @override
  void _removeTickerFollow({required String symbol}) {
    SpotPublicWsManager()
        .removeChannel(SpotPublicTopic(SpotPublicEvent.ticker, args: [symbol]));
    SpotPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveTickerData(
      SpotPublicWsManager manager, MSXSpotTicker24h data, String symbol) {
    if (_lastSymbol != symbol) return;
    MSXSpotTickerCacheManager.tickersUpdate([data]);
    delegate?.didReceiveTickerData(data.toTickerModel());
  }
}

class MSXStockTickerRepository extends MSXTickerRepository with StockPublicListener {
  MSXStockTickerRepository({super.delegate});

  @override
  Future<dynamic> _getTicker({required String symbol}) async {
    final ticker = await MSXStocksApi.getStockTicker(symbol);
    if (ticker != null) {
      delegate?.didReceiveTickerData(ticker.toTickerModel());
    }
    return;
  }

  @override
  void _addTickerFollow({required String symbol}) {
    StockPublicWsManager()
        .addChannel(StockPublicTopic(StockPublicEvent.ticker, args: [symbol]));
    StockPublicWsManager().addListener(this);
  }

  @override
  void _removeTickerFollow({required String symbol}) {
    StockPublicWsManager()
        .removeChannel(StockPublicTopic(StockPublicEvent.ticker, args: [symbol]));
    StockPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveTickerData(
      StockPublicWsManager manager, MSXStocksTicker24h data, String symbol) {
    // MSXSpotTickerCacheManager.tickersUpdate([data]);
    delegate?.didReceiveTickerData(data.toTickerModel());
  }
}

class MSXFuturesTickerRepository extends MSXTickerRepository with FuturesListener {
  MSXFuturesTickerRepository({required this.type, super.delegate});

  final MSXKlineMarketType type;

  @override
  Future<dynamic> _getTicker({required String symbol}) async {
    final result = await MSXFuturesRepository(type: type).ticker(symbol: symbol);
    if (result != null) {
      delegate?.didReceiveTickerData(result.toTickerModel());
    }
    final marketPrice =
        await MSXFuturesRepository(type: type).markPrice(symbol: symbol);
    if (marketPrice != null) {
      final sortList =
          marketPrice.sortedBy((element) => element.timestamp ?? 0);
      delegate?.didReceiveMarkIndexPriceData(sortList.first);
    }
    final indexPrice =
        await MSXFuturesRepository(type: type).symbolIndexPrice(symbol: symbol);
    if (indexPrice != null) {
      delegate?.didReceiveMarkIndexPriceData(indexPrice);
    }
    return;
  }

  @override
  void _addTickerFollow({required String symbol}) {
    type
        .wsManager()
        .addChannel(FuturesTopic(FuturesEvent.ticker, args: [symbol]));
    type
        .wsManager()
        .addChannel(FuturesTopic(FuturesEvent.indexPrice, args: [symbol]));
    type
        .wsManager()
        .addChannel(FuturesTopic(FuturesEvent.markPrice, args: [symbol]));
    type.wsManager().addListener(this);
  }

  @override
  void _removeTickerFollow({required String symbol}) {
    type
        .wsManager()
        .removeChannel(FuturesTopic(FuturesEvent.ticker, args: [symbol]));
    type
        .wsManager()
        .removeChannel(FuturesTopic(FuturesEvent.indexPrice, args: [symbol]));
    type
        .wsManager()
        .removeChannel(FuturesTopic(FuturesEvent.markPrice, args: [symbol]));
    type.wsManager().removeListener(this);
  }

  // MARK: - FuturesListener

  @override
  void didReceiveFuturesTickerData(
      FuturesWsManager manager, MSXFuturesTicker data, String symbol) {
    MSXFuturesTickersCacheManager.tickersUpdate(type: type, data: [data]);
    delegate?.didReceiveTickerData(data.toTickerModel());
  }

  @override
  void didReceiveFuturesMarkPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
    MSXFuturesTickersCacheManager.markPricesUpdate(type: type, data: data);
    delegate?.didReceiveMarkIndexPriceData(data);
  }

  @override
  void didReceiveFuturesIndexPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {
    delegate?.didReceiveMarkIndexPriceData(data);
  }
}

extension MSXSpotTicker24hExt on MSXSpotTicker24h {
  MSXTickerModel toTickerModel() {
    return MSXTickerModel(
        symbol: symbol,
        changeRate: changeRate,
        open: open,
        low: low,
        high: high,
        close: close,
        quantity: quantity,
        volume: volume,
        rawOpen: rawOpen,
        changeValue: changeValue,
        marketSession: marketSession,
        eventTime: eventTime,
        rwaExtra: rwaExtra);
  }
}

extension MSXStockTicker24hExt on MSXStocksTicker24h {
  MSXTickerModel toTickerModel() {
    return MSXTickerModel(
        symbol: symbol,
        changeRate: changeRate,
        open: open,
        low: low,
        high: high,
        close: close,
        quantity: quantity,
        volume: volume);
  }
}

extension MSXFuturesTickerExt on MSXFuturesTicker {
  MSXTickerModel toTickerModel() {
    return MSXTickerModel(
        symbol: symbol,
        changeRate: changeRate,
        open: open,
        low: low,
        high: high,
        close: close,
        quantity: quantity,
        volume: volume,
        rawOpen: rawOpen ?? open,
        marketSession: marketSession,
        eventTime: eventTime);
  }
}
