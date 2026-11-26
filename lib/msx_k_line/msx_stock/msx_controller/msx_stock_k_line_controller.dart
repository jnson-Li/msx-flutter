import 'package:msx/msx_performance/msx_sentry_home_performance.dart';

import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_trade_repository.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:msx/msx_k_line/msx_stock/msx_page/msx_stock_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';
import 'package:msx/msx_k_line/msx_utils/msx_realtime_kline_merger.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:k_chart/flutter_k_chart.dart';
import 'package:worker_manager/worker_manager.dart';

import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';

class MSXStockKLineController extends GetxController
    with MSXKlineListener, StockPublicListener, MSXDepthListener, MSXTradeListener {
  static const String stockKLineUpdate = 'stockKLineUpdate';
  static const String stockKLineDepthUpdate = 'stockKLineDepthUpdate';
  static const String stockKLineRecentTradeUpdate = 'stockKLineRecentTradeUpdate';

  static const int maxTradeRecord = 50;
  static const int maxKline = 300;

  RxString symbol = ''.obs;
  RxBool isFavorite = false.obs;

  Rxn<MSXStocksMarketModel> stocksMarketModel = Rxn(null);

  MSXStocksTicker24h? ticker;

  // 上一次的价格
  String lastPrice = '';
  // 当前价格
  String? currentPrice;

  MSXKlineInterval currentInterval = MSXKlineInterval.minute15;

  /// K线数据
  List<KLineEntity>? klineDatas;
  late MSXStockKlineRepository _klineRepository;
  String? _displayedKlineContext;
  int _klineProcessingVersion = 0;

  bool inLoading = true;
  bool isLoadKlineDataFailure = false;

  RxBool wsUpdateSignal = true.obs;
  Timer? _wsUpdateTimer;

  List<DepthEntity>? bidEntity;
  List<DepthEntity>? askEntity;
  List<MSXDepthItemWidgetModel>? depthDatas;
  List<MSXStockTradeRecordWidgetModel>? tradeRecords;

  late MSXStockDepthRepository stockDepthRepository;
  late MSXTradeRepository _tradeRepository;

  ///websocket是否订阅的标识
  bool wsStartFlag = false;

  /// 页面滑动控制器，当前页面切换币种展示时，滚动到最顶部
  ScrollController scrollController = ScrollController();

  MSXStockKLineController(String symbolCode) {
    symbol.value = symbolCode;
    stockDepthRepository = MSXStockDepthRepository(
        getAmountPrecision: () {
          return 0;
        },
        needFormatted: true,
        delegate: this,
        getPricePrecision: () {
          return stocksMarketModel.value?.symbol.pricePrecision ?? 4;
        });
    _klineRepository = MSXStockKlineRepository(delegate: this);
    _tradeRepository = MSXStockTradeRepository(delegate: this);
    initToken();
  }


  Future<void> initToken() async {

    currentInterval = await MSXKlineDataPrefs.getStockSelectedInterval();
    stocksMarketModel.value = stocksDataController.getMarketModel(symbol.value);

    getFavorites();
    startWsFollow();
  }

  int get pricePrecision => stocksMarketModel.value?.symbol.pricePrecision ?? 4;

  void handleFavorite(BuildContext context) {
    isFavorite.value = !isFavorite.value;
    favStockController.setOptional(context, symbol.value, isFavorite.value);
  }

  void getFavorites() {
    isFavorite.value = stocksMarketModel.value?.isFavorite.value ?? false;
  }

  /// 更新时间间隔
  void updateTimeInterval(MSXKlineInterval interval) {
    inLoading = true;
    currentInterval = interval;
    _displayedKlineContext = null;
    _klineProcessingVersion++;

    _klineRepository.stopKlineFollow();

    _klineRepository.startKlineFollow(
        symbol: symbol.value, interval: interval.key(),);
    update([stockKLineUpdate]);
  }

  /// 获取历史 k线 数据
  void getKlineHistory() {
    if (klineDatas?.isNotEmpty ?? false) {
      int endTime = klineDatas?.first.time ?? 0;
      _klineRepository.getKlineHistory(
          symbol: symbol.value, interval: currentInterval.key(), endTime: (endTime / 1000).toInt() - 1,
          timezone: timeZoneSettingController.timezone);
    }
  }

  /// 改变市场
  void changeSymbol(String newSymbol,) {
    if (symbol.value != newSymbol) {
      stopWsFollow();
      symbol.value = newSymbol;
      _clearData();
      refresh();
    }
  }

  /// 刷新
  @override
  void refresh() {
    inLoading = true;
    initToken();

    update([stockKLineUpdate]);

  }

  /// 清理数据
  void _clearData() {
    klineDatas = null;
    _displayedKlineContext = null;
    _klineProcessingVersion++;
    depthDatas = null;
    bidEntity = null;
    askEntity = null;
  }

  /// 开始订阅
  void startWsFollow() async {
    if (wsStartFlag) {
      return;
    }
    wsStartFlag = true;
    StockPublicWsManager().addListener(this);

    _klineRepository.startKlineFollow(
        symbol: symbol.value, interval: currentInterval.key(),);

    _startTickerFollow();
    _startLatestTradeFollow();
    stockDepthRepository.startDepthFollow(symbol: symbol.value, limit: depthLimit);
    _tradeRepository.startTradeFollow(symbol: symbol.value, limit: 30);
    _wsUpdateTimer = Timer.periodic(const Duration(seconds: 1), (time) {
      wsUpdateSignal.toggle();
      lastPrice = ticker?.close ?? '';
    });

  }

  /// 停止订阅
  void stopWsFollow() {
    if (!wsStartFlag) {
      return;
    }
    wsStartFlag = false;
    _wsUpdateTimer?.cancel();
    _wsUpdateTimer = null;

    _klineRepository.stopKlineFollow();
    _stopTickerFollow();
    _stopLatestTradeFollow();
    stockDepthRepository.stopDepthFollow();
    _tradeRepository.stopTradeFollow();
    StockPublicWsManager().removeListener(this);
  }

  void _startTickerFollow() {
    StockPublicWsManager().addChannel(
        StockPublicTopic(StockPublicEvent.ticker, args: [symbol.value]));
  }

  void _stopTickerFollow() {
    StockPublicWsManager().removeChannel(
        StockPublicTopic(StockPublicEvent.ticker, args: [symbol.value]));
  }

  int get depthLimit {
    if (stocksMarketModel.value?.symbol.market == 'US') {
      return 1;
    } else {
      return 5;
    }
  }

  void _startLatestTradeFollow() {
    StockPublicWsManager().addChannel(
        StockPublicTopic(StockPublicEvent.trade, args: [symbol.value]));
  }

  void _stopLatestTradeFollow() {
    StockPublicWsManager().removeChannel(
        StockPublicTopic(StockPublicEvent.trade, args: [symbol.value]));
  }

  @override
  void didReceiveHistoryKlineDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone}) {
    if (symbol != this.symbol.value) {
      return;
    }
    if (currentInterval.key() != interval ||
        timezone != timeZoneSettingController.timezone) {
      return;
    }
    _processingKlineData(
      datas,
      _klineContextKey(symbol, interval, timezone),
    );
  }

  @override
  void didReceiveKlineDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone}) {
    if (symbol != this.symbol.value) {
      return;
    }
    if (currentInterval.key() != interval ||
        timezone != timeZoneSettingController.timezone) {
      return;
    }
    final contextKey = _klineContextKey(symbol, interval, timezone);

    // 股票成交推送不参与 K 线绘制；这里只在服务器换柱时补齐旧柱最终收盘。
    final mergedDatas = MSXRealtimeKlineMerger.mergeServerBars(
      serverBars: datas,
      displayedBars: _displayedKlineContext == contextKey ? klineDatas : null,
    );
    _processingKlineData(mergedDatas, contextKey);
    if (datas.isNotEmpty) {
      currentPrice = datas.last.close.toString();
    }
  }

  @override
  void loadKlineDatasFailure() {
    isLoadKlineDataFailure = true;
    inLoading = false;
    update([stockKLineUpdate]);
  }

  String _klineContextKey(String symbol, String interval, int timezone) {
    return '${symbol.toLowerCase()}@$interval@$timezone';
  }

  // K 线数据处理：仅允许最新市场上下文的异步计算结果更新图表。
  void _processingKlineData(List<KLineEntity> data, String contextKey) async {
    return await MSXSentryHomePerformance.observePageData(
        'kline_indicators', () => _sentryProcessingKlineData(data, contextKey),
        pages: {
          '/k-line-main',
          '/stock-k-line',
          '/on-chain-k-line',
          '/k-line-fullscreen'
        },
        once: true);
  }

  Future<void> _sentryProcessingKlineData(
      List<KLineEntity> data, String contextKey) async {
    final processingVersion = ++_klineProcessingVersion;
    final params = await MSXKlineIndicatorPrefs.getAwaitIndicatorSP();
    var mainChartStyle = MainChartStyle();
    var secondaryChartStyle = SecondaryChartStyle();
    mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        mainChartStyle, params.ma, params.ema, params.boll, params.sar);
    secondaryChartStyle =
        MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
            secondaryChartStyle,
            params.macd,
            params.kdj,
            params.rsi,
            params.wr,
            params.obv,
            params.stochRSI);
    await DataUtil.resolveData(data, mainChartStyle, secondaryChartStyle).then(
      (value) {
        if (processingVersion != _klineProcessingVersion) {
          return;
        }
        klineDatas = value;
        _displayedKlineContext = contextKey;
        isLoadKlineDataFailure = false;
        inLoading = false;
        update([stockKLineUpdate]);
      },
    );
  }

  @override
  void didReceiveTickerData(
      StockPublicWsManager manager, MSXStocksTicker24h data, String symbol) {
    if (symbol != this.symbol.value) {
      return;
    }

    ticker = data;
    currentPrice = ticker?.close;
  }

  @override
  void didReceiveDepthData({required String symbol, required List<MSXDepthItem> asks, required List<MSXDepthItem> bids}) {

    bidEntity = [];
    for (var e in bids) {
      if (e.price != 0) {
        bidEntity!.add(DepthEntity(e.price, e.depthAmount));
      }
    }
    askEntity = [];
    for (var e in asks) {
      if (e.price != 0) {
        askEntity!.add(DepthEntity(e.price, e.depthAmount));
      }
    }

    update([stockKLineUpdate]);
  }

  @override
  Future<void> didReceiveFormattedDepthData(String symbol, List<MSXDepthItemModel> listBuy, List<MSXDepthItemModel> listSell) async {

    if (symbol.toLowerCase() != this.symbol.value.toLowerCase()) {
      return;
    }
    final message = MSXJCDepthComputeMessage(
      marketType: MSXKlineMarketType.stock,
      currentPrice: currentPrice,
      asks: listSell,
      bids: listBuy,
      futuresMarketConfig: null,
      futuresUnitType: MSXUnitType.amount,
      isChineseLang: MSXAppInfoManager().languageIsChinese(),
      isChineseSimple: MSXAppInfoManager().languageIsSimpleChinese(),
      mGroupingSeparator: MSXAppInfoManager().groupSeparator(),
      mDecimalSeparator: MSXAppInfoManager().decimalSeparator(),
    );

    /// 子isolate 进行计算逻辑
    // final resp = await compute(_recalculateDepthAmount, message);
    final resp = await workerManager.execute(() => MSXKlineDataRepository.recalculateDepthAmount(message));
    depthDatas = resp;
    update([stockKLineDepthUpdate]);
  }

  @override
  void didReceiveTradeRecentDatas(List<MSXTradeModel> datas, {required bool isFull, required String symbol}) {
    if (symbol.toLowerCase() != this.symbol.value.toLowerCase()) {
      return;
    }
    var values = <MSXStockTradeRecordWidgetModel>[];
    for (var i = 0; i < datas.length; i++) {
      final data = datas[i];
      var amount = data.amount?.toDouble();
      values.add(MSXStockTradeRecordWidgetModel(
          time: data.time,
          price: data.price,
          amount: amount?.toAbbreviationString(scale: 0),
          symbol: data.symbol,
          direction: data.direction));
    }

    List<MSXStockTradeRecordWidgetModel> combineList;
    if (isFull) {
      combineList = values;
    } else {
      combineList = values + (tradeRecords ?? <MSXStockTradeRecordWidgetModel>[]);
    }
    final sortList =
    combineList.sortedByDescending((element) => element.time ?? 0).toList();

    tradeRecords = sortList.take(30).toList();
    update([stockKLineRecentTradeUpdate]);
  }

}
