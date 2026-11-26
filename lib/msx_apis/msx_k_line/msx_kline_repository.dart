import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:k_chart/flutter_k_chart.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

abstract class MSXKlineListener {
  /// 接收到K线数据
  void didReceiveKlineDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone});

  /// 请求K线数据报错
  void loadKlineDatasFailure();

  /// 接收到历史K线数据
  void didReceiveHistoryKlineDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone});
}

abstract class MSXKlineRepository {
  MSXKlineRepository({this.delegate});

  MSXKlineListener? delegate;

  /// 上次订阅的市场
  String? _lastSymbol;

  /// 上次的时间类型
  String? _lastInterval;
  int? _lastTimezone;

  /// 切换价格基准或重新订阅后，旧的 K 线回包不再写入。
  int _klineRequestToken = 0;

  /// 竖屏最新价/标记价。现货和全屏不调用，合约子类才会改请求。
  void updateKlineSeries(MSXKlinePriceBasis basis) {}

  void _invalidatePendingKline() {
    _klineRequestToken++;
    _cacheDatas.clear();
  }

  /// 开始订阅
  void startKlineFollow({required String symbol, required String interval}) {
    _klineRequestToken++;
    if (_lastSymbol != null && _lastInterval != null && _lastTimezone != null) {
      _removeFollow(symbol: _lastSymbol!, interval: _lastInterval!, timezone: _lastTimezone!);
    }

    _getData(symbol: symbol, interval: interval);
  }
  /// 开始订阅
  void startOnChainKlineFollow({required String symbol, required String interval, required int endTime, required int beginTime}) {
    if (_lastSymbol != null && _lastInterval != null && _lastTimezone != null) {
      _removeFollow(symbol: _lastSymbol!, interval: _lastInterval!, timezone: _lastTimezone!);
    }
    _getOnChainData(symbol: symbol, interval: interval, endTime: endTime, beginTime: beginTime);
  }

  /// 停止订阅
  void stopKlineFollow() {
    if (_lastSymbol != null && _lastInterval != null && _lastTimezone != null) {
      _removeFollow(symbol: _lastSymbol!, interval: _lastInterval!, timezone: _lastTimezone!);
    }
  }

  /// 获取历史 k线 数据
  void getKlineHistory(
      {required String symbol, required String interval, required int endTime, required int timezone});

  /// 获取历史 k线 数据
  void getOnChainKlineHistory(
      {required String symbol, required String interval, required int endTime, required int beginTime, required int timezone}) {}

  /// 请求 k 线数据
  void _getData({required String symbol, required String interval}) {
    final token = _klineRequestToken;
    int timezone = timeZoneSettingController.timezone;
    MSXSentryHomePerformance.observePageData(
        'kline_snapshot',
        () => _getKline(symbol: symbol, interval: interval, timezone: timezone)
                .then((value) {
              // 价格基准或交易对已经换过，这份回包属于上一次订阅。
              if (token != _klineRequestToken) {
                return;
              }
              if (value != null) {
                _receiveNewDatas(value,
                    symbol: symbol, interval: interval, timezone: timezone);
                _addFollow(
                    symbol: symbol, interval: interval, timezone: timezone);
              } else {
                delegate?.loadKlineDatasFailure();
              }
            }).onError((error, stackTrace) {
              if (token != _klineRequestToken) {
                return;
              }
              delegate?.loadKlineDatasFailure();
            }),
        pages: {
          '/k-line-main',
          '/stock-k-line',
          '/on-chain-k-line',
          '/k-line-fullscreen',
          '/main/trade'
        });
  }

  /// 请求 k 线数据
  void _getOnChainData({required String symbol, required String interval, required int endTime, required int beginTime}) {
    int timezone = timeZoneSettingController.timezone;
    _getOnChainKline(symbol: symbol, interval: interval, endTime: endTime, beginTime: beginTime, timezone: timezone).then((value) {
      if (value != null) {
        _receiveNewDatas(value, symbol: symbol, interval: interval, timezone: timezone);
        _addFollow(symbol: symbol, interval: interval, timezone: timezone);
      } else {
        delegate?.loadKlineDatasFailure();
      }
    }).onError((error, stackTrace) {
      delegate?.loadKlineDatasFailure();
    });
  }

  /// 获取 k线 数据
  Future<List<KLineEntity>?> _getKline(
      {required String symbol, required String interval, required int timezone,});

  /// 获取 k线 数据
  Future<List<KLineEntity>?> _getOnChainKline(
      {required String symbol, required String interval, required int endTime, required int beginTime, required int timezone,}){
    return Future.value(null);
  }

  /// 开始订阅
  void _addFollow({required String symbol, required String interval, required int timezone}) {
    _lastSymbol = symbol;
    _lastInterval = interval;
    _lastTimezone = timezone;
    _addKlineFollow(symbol: symbol, interval: interval, timezone: timezone);
  }

  void _addKlineFollow({required String symbol, required String interval, required int timezone});

  /// 取消订阅
  void _removeFollow({required String symbol, required String interval, required int timezone,}) {
    _lastSymbol = null;
    _lastInterval = null;
    _lastTimezone = null;

    _removeKlineFollow(symbol: symbol, interval: interval, timezone: timezone);
  }

  void _removeKlineFollow({required String symbol, required String interval, required int timezone});

  /// 数据缓存
  final _cacheDatas = <String, Map<String, KLineEntity>>{};

  void _receiveNewDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone}) {
    String cacheKey = symbol + interval + 'zone${timezone}';
    var list = _cacheDatas[cacheKey] ?? <String, KLineEntity>{};
    for (var data in datas) {
      list[symbol + interval + data.time.toString()] = data;
    }
    _cacheDatas[cacheKey] = list;

    var sortedList =
        list.values.sorted((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));

    delegate?.didReceiveKlineDatas(sortedList,
        symbol: symbol, interval: interval, timezone: timezone);
  }

  void _receiveHistoryDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone}) {

    String cacheKey = symbol + interval + 'zone${timezone}';
    var list = _cacheDatas[cacheKey] ?? <String, KLineEntity>{};
    for (var data in datas) {
      list[symbol + interval + data.time.toString()] = data;
    }
    _cacheDatas[cacheKey] = list;

    var sortedList =
        list.values.sorted((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));

    delegate?.didReceiveHistoryKlineDatas(sortedList,
        symbol: symbol, interval: interval, timezone: timezone);
  }
}

class MSXStockKlineRepository extends MSXKlineRepository with StockPublicListener {
  MSXStockKlineRepository({super.delegate});

  @override
  void getKlineHistory(
      {required String symbol,
      required String interval,
      required int endTime,
        required int timezone}) {
    MSXStocksApi
        .getKline(symbol: symbol, interval: interval, endTime: endTime)
        .then((value) {
      if (value != null) {
        final datas = value.map((e) => e.toKLineEntity()).toList();
        _receiveHistoryDatas(datas, symbol: symbol, interval: interval, timezone: timezone);
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  @override
  Future<List<KLineEntity>?> _getKline(
      {required String symbol, required String interval, required int timezone,}) async {
    final result =
        await MSXStocksApi.getKline(symbol: symbol, interval: interval,);
    if (result != null) {
      return result.map((e) => e.toKLineEntity()).toList();
    }
    return null;
  }

  @override
  void _addKlineFollow({required String symbol, required String interval, required int timezone}) {
    StockPublicWsManager().addChannel(
        StockPublicTopic(StockPublicEvent.kline, args: [symbol, interval]));
    StockPublicWsManager().addListener(this);
  }

  @override
  void _removeKlineFollow({required String symbol, required String interval, required int timezone}) {
    StockPublicWsManager().removeChannel(
        StockPublicTopic(StockPublicEvent.kline, args: [symbol, interval]));
    StockPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveKlineData(StockPublicWsManager manager, MSXSpotKline data,
      String symbol, String interval, int timezone) {
    _receiveNewDatas([data.toKLineEntity()],
        symbol: symbol, interval: interval, timezone: timeZoneSettingController.timezone);
  }
}

class MSXSpotKlineRepository extends MSXKlineRepository with SpotPublicListener {
  MSXSpotKlineRepository({super.delegate});

  @override
  void getKlineHistory(
      {required String symbol,
        required String interval,
        required int endTime,
        required int timezone}) {
    MSXSpotRepository()
        .kline(symbol: symbol, interval: interval, endTime: endTime, timezone: timezone)
        .then((value) {
      if (value != null) {
        final datas = value.map((e) => e.toSpotKLineEntity()).toList();
        _receiveHistoryDatas(datas, symbol: symbol, interval: interval, timezone: timezone);
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  @override
  Future<List<KLineEntity>?> _getKline(
      {required String symbol, required String interval, required int timezone,}) async {
    final result =
    await MSXSpotRepository().kline(symbol: symbol, interval: interval, timezone: timezone);
    if (result != null) {
      return result.map((e) => e.toSpotKLineEntity()).toList();
    }
    return null;
  }

  @override
  void _addKlineFollow({required String symbol, required String interval, required int timezone}) {
    SpotPublicWsManager().addChannel(
        SpotPublicTopic(SpotPublicEvent.kline, args: [symbol, interval, timezone]));
    SpotPublicWsManager().addListener(this);
  }

  @override
  void _removeKlineFollow({required String symbol, required String interval, required int timezone}) {
    SpotPublicWsManager().removeChannel(
        SpotPublicTopic(SpotPublicEvent.kline, args: [symbol, interval, timezone]));
    SpotPublicWsManager().removeListener(this);
  }

  // MARK: - SpotPublicListener

  @override
  void didReceiveKlineData(SpotPublicWsManager manager, MSXSpotKline data,
      String symbol, String interval, int timezone) {
    _receiveNewDatas([data.toSpotKLineEntity()],
        symbol: symbol, interval: interval, timezone: timezone);
  }
}


class MSXOnChainKlineRepository extends MSXKlineRepository {
  MSXOnChainKlineRepository({super.delegate});

  /// on chain交易对，symbol需要传address
  @override
  void getKlineHistory(
      {required String symbol,
      required String interval,
      required int endTime,
      required int timezone
      }) {

  }

  @override
  void getOnChainKlineHistory({required String symbol, required String interval, required int endTime, required int beginTime, required int timezone}) {
    MSXOnChainQuotaApi.getTokenKline(symbol, interval, endTime, beginTime, timezone)
        .then((value) {
      if (value != null) {
        final wrapperData = value.map((e) => e.toOnChainKLineEntity()).toList();
        _receiveHistoryDatas(wrapperData, symbol: symbol, interval: interval, timezone: timezone);
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// on chain交易对，symbol需要传address
  @override
  Future<List<KLineEntity>?> _getKline(
      {required String symbol, required String interval, required int timezone,}) async {
    final result = await MSXOnChainQuotaApi.getTokenKline(symbol, interval, null, null, timezone);
    final wrapperData = result?.map((e) => e.toOnChainKLineEntity()).toList();
    return wrapperData;
  }
  /// on chain交易对，symbol需要传address
  @override
  Future<List<KLineEntity>?> _getOnChainKline({
    required String symbol,
    required String interval,
    required int endTime,
    required int beginTime,
    required int timezone,
  }) async {
    final result = await MSXOnChainQuotaApi.getTokenKline(
      symbol,
      interval,
      endTime,
      beginTime,
      timezone,
    );
    final wrapperData = result?.map((e) => e.toOnChainKLineEntity()).toList();
    return wrapperData;
  }

  /// on chain交易对，symbol需要传address
  @override
  void _addKlineFollow({required String symbol, required String interval, required int timezone}) {
    MSXOnChainTracker.trackUserWebSocketEvent(
      topic: 'OnChain订阅kline',
      extraData: {
        'symbol': symbol,
        'interval': interval,
        'timezone': timezone,
      },
    );
    // OnChainPublicWsManager().addChannel(
    //     OnChainPublicTopic(OnChainPublicEvent.kline, args: [symbol, interval, timezone]));
    // OnChainPublicWsManager().addListener(this);
  }

  /// on chain交易对，symbol需要传address
  @override
  void _removeKlineFollow({required String symbol, required String interval, required int timezone}) {
    MSXOnChainTracker.trackUserWebSocketEvent(
      topic: 'OnChain取消订阅kline',
      extraData: {
        'symbol': symbol,
        'interval': interval,
        'timezone': timezone,
      },
    );
    // OnChainPublicWsManager().removeChannel(
    //     OnChainPublicTopic(OnChainPublicEvent.kline, args: [symbol, interval, timezone]));
    // OnChainPublicWsManager().removeListener(this);
  }

  @override
  void didReceiveKlineData(MSXSpotKline data,
      String symbol, String interval, int timezone) {
    _receiveNewDatas([data.toOnChainKLineEntity()],
        symbol: symbol, interval: interval, timezone: timezone);
  }
}

class MSXFuturesKlineRepository extends MSXKlineRepository with FuturesListener {
  MSXFuturesKlineRepository({required this.type, super.delegate});

  final MSXKlineMarketType type;

  MSXKlinePriceBasis _series = MSXKlinePriceBasis.latest;

  bool get _useMarkSeries =>
      msxKlineUsesMarkSeries(marketType: type, basis: _series);

  String? get _priceType => _useMarkSeries ? msxKlineMarkPriceType : null;

  @override
  void updateKlineSeries(MSXKlinePriceBasis basis) {
    _series = basis;
    // 旧的最新价回包和缓存不能混进标记价 K 线。
    _invalidatePendingKline();
  }

  List<Object> _topicArgs(String symbol, String interval, int timezone) {
    return msxFuturesKlineTopicArgs(
      rwa: type == MSXKlineMarketType.rwaFutures,
      symbol: symbol,
      interval: interval,
      timezone: timezone,
      markSeries: _useMarkSeries,
    );
  }

  @override
  void getKlineHistory(
      {required String symbol,
      required String interval,
      required int endTime,
      required int timezone}) {
    final token = _klineRequestToken;
    MSXFuturesRepository(type: type)
        .kline(
            symbol: symbol,
            interval: interval,
            endTime: endTime,
            timezone: timezone,
            priceType: _priceType)
        .then((value) {
      if (token != _klineRequestToken || value == null) {
        return;
      }
      final datas = value.map((e) => e.toKLineEntity()).toList();
      _receiveHistoryDatas(datas, symbol: symbol, interval: interval, timezone: timezone);
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  @override
  Future<List<KLineEntity>?> _getKline(
      {required String symbol, required String interval, required int timezone,}) async {
    final result = await MSXFuturesRepository(type: type).kline(
        symbol: symbol,
        interval: interval,
        timezone: timezone,
        priceType: _priceType);
    if (result != null) {
      return result.map((e) => e.toKLineEntity()).toList();
    }
    return null;
  }

  @override
  void _addKlineFollow({required String symbol, required String interval, required int timezone}) {
    type.wsManager().addChannel(
        FuturesTopic(FuturesEvent.kline, args: _topicArgs(symbol, interval, timezone)));
    type.wsManager().addListener(this);
  }

  @override
  void _removeKlineFollow({required String symbol, required String interval, required int timezone}) {
    type.wsManager().removeChannel(
        FuturesTopic(FuturesEvent.kline, args: _topicArgs(symbol, interval, timezone)));
    type.wsManager().removeListener(this);
  }

  // MARK: - FuturesListener

  @override
  void didReceiveFuturesKlineData(FuturesWsManager manager, MSXFuturesKline data,
      String symbol, String interval, int timezone) {
    final trading = _lastSymbol;
    if (trading == null ||
        !msxKlineAcceptsStreamSymbol(
          tradingSymbol: trading,
          streamSymbol: symbol,
          markSeries: _useMarkSeries,
        )) {
      return;
    }
    // RWA 的 WS 主题不回传时区；按当前请求时区写入缓存，保持与 HTTP 首屏一致。
    // 标记价推送的交易对是 btc_mark，页面仍按原交易对接收。
    _receiveNewDatas([data.toKLineEntity()],
        symbol: trading, interval: interval,
        timezone: type == MSXKlineMarketType.rwaFutures ? _lastTimezone ?? timezone : timezone);
  }
}

extension MSXSpotKlineExt on MSXSpotKline {
  /// 币币现货与 RWA 现货：接口和推送里 `q` 是成交量，`v` 是成交额。
  /// 副图成交量柱沿用成交量，成交额放在 turnover，浮窗在成交量下方展示。
  /// 股票和链上仍使用下面的 [toKLineEntity]、[toOnChainKLineEntity]，不产生成交额。
  KLineEntity toSpotKLineEntity() {
    return KLineEntity.fromCustom(
        open: double.tryParse(open ?? '0') ?? 0,
        close: double.tryParse(close ?? '0') ?? 0,
        time: time,
        high: double.tryParse(high ?? '0') ?? 0,
        low: double.tryParse(low ?? '0') ?? 0,
        vol: double.tryParse(quantity ?? '0') ?? 0,
        amount: double.tryParse(quantity ?? '0'),
        turnover: double.tryParse(volume ?? ''));
  }

  KLineEntity toKLineEntity() {
    return KLineEntity.fromCustom(
        open: double.tryParse(open ?? '0') ?? 0,
        close: double.tryParse(close ?? '0') ?? 0,
        time: time,
        high: double.tryParse(high ?? '0') ?? 0,
        low: double.tryParse(low ?? '0') ?? 0,
        vol: double.tryParse(quantity ?? '0') ?? 0,
        amount: double.tryParse(quantity ?? '0'));
  }
  KLineEntity toOnChainKLineEntity() {
    return KLineEntity.fromCustom(
        open: double.tryParse(open ?? '0') ?? 0,
        close: double.tryParse(close ?? '0') ?? 0,
        time: (time ?? 0) * 1000,
        high: double.tryParse(high ?? '0') ?? 0,
        low: double.tryParse(low ?? '0') ?? 0,
        vol: double.tryParse(quantity ?? '0') ?? 0,
        amount: double.tryParse(quantity ?? '0'));
  }
}

extension MSXFuturesKlineExt on MSXFuturesKline {
  /// 合约 K 线：接口和推送里 `a` 是成交量，`v` 是成交额。
  /// 副图成交量柱沿用成交量，成交额单独放在 turnover，浮窗在成交量下方展示。
  KLineEntity toKLineEntity() {
    return KLineEntity.fromCustom(
        open: double.tryParse(open ?? '0') ?? 0,
        close: double.tryParse(close ?? '0') ?? 0,
        time: time,
        high: double.tryParse(high ?? '0') ?? 0,
        low: double.tryParse(low ?? '0') ?? 0,
        vol: double.tryParse(quantity ?? '0') ?? 0,
        amount: double.tryParse(quantity ?? '0'),
        turnover: double.tryParse(volume ?? ''));
  }
}
