
import 'dart:async';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_repository.dart';
import 'package:msx/msx_apis/web_socket/on_chain_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';

import 'package:k_chart/flutter_k_chart.dart';

import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';

class MSXOnChainKLineController extends GetxController
    with MSXKlineListener {
  static const String onChainKLineUpdate = 'onChainKLineUpdate';
  static const String riskTipsShowId = 'riskTipsShowId';
  static const String singlePoolUpdate = 'singlePoolUpdate';
  static const String tickerDataUpdate = 'tickerDataUpdate';


  static const int maxTradeRecord = 50;
  static const int maxKline = 300;

  String chain;
  RxString symbol = ''.obs;
  String address;
  Rxn<MSXOnChainTokenDetailModel> tokenDetail = Rxn();
  RxBool isFavorite = false.obs;

  MSXOnChainTickerModel? ticker = null;

  // 上一次的价格
  String lastPrice = '';
  // 当前价格
  String? currentPrice;

  MSXKlineInterval currentInterval = MSXKlineInterval.minute15;

  /// K线数据
  List<KLineEntity>? klineDatas;
  late MSXOnChainKlineRepository _klineRepository;

  bool inLoading = true;
  bool isLoadKlineDataFailure = false;

  RxBool wsUpdateSignal = true.obs;
  Timer? _wsUpdateTimer;

  /// 页面滑动控制器，当前页面切换币种展示时，滚动到最顶部
  ScrollController scrollController = ScrollController();

  StreamSubscription? timezoneStreamSubscription;

  /// K线顶部顶部是否显示风险提示tips
  bool bRiskTipsShow = true;

  MSXOnChainKLineController(this.chain, String symbolName, this.address) {
    symbol.value = symbolName;
    initToken();

    timezoneStreamSubscription = timeZoneSettingController.timezoneRx.listen((value) {
      if (tokenDetail.value != null) {
        startWsFollow();
      }
    });
  }

  void onClose() {
    timezoneStreamSubscription?.cancel();
  }

  Future<void> initToken() async {
    MSXOnChainTracker.trackNormalEvent(
      'OnChainK线页当前展示代币',
      extraData: {
        'symbol': symbol.value,
        'address': address,
      },
    );
    currentInterval = await MSXKlineDataPrefs.getOnChainSelectedInterval();
    _klineRepository = MSXOnChainKlineRepository(delegate: this);
    getFavorites();
    getTokenDetail();

    startWsFollow();
  }

  Future<void> getTokenDetail() async {
    try {
      var result =
      await MSXOnChainQuotaApi.getTokenDetail(chain, symbol.value, address);
      tokenDetail.value = result;
      updateRiskTipsShowStatus();
    } catch(e) {
      if (e is MSXJCBizError && e.code == '506') {
        // 代币不存在，切换为默认代币
        MSXOnChainQuotaModel model = MSXOnChainQuotaApi.getDefaultSymbol();
        changeSymbol(
          newAddress: model.contractAddress ?? '',
          newSymbol: model.symbol ?? '',
          newChain: model.chain?.toLowerCase() ?? '',
        );
      }
    }
  }


  /// 更新代币风险提示tips的显示状态
  /// ctlResult：不为空则视为强制控制状态，为空则以Detail数据为显示依据
  /// 1.手动关闭按钮，不显示
  /// 2.tokenDetail更新
  /// 3.页面重见
  void updateRiskTipsShowStatus({bool? ctlResult}) {
    if (ctlResult != null) {
      bRiskTipsShow = ctlResult;
      update([MSXOnChainKLineController.riskTipsShowId]);
      return;
    }
    update([MSXOnChainKLineController.riskTipsShowId]);
  }

  void handleFavorite() {
    if (tokenDetail.value == null) {
      return;
    }
    favOnChainController.setOptionalBySymbol(
        tokenDetail.value!, !isFavorite.value);
    isFavorite.value = !isFavorite.value;
  }

  void getFavorites() {
    isFavorite.value =
        favOnChainController.checkOptionStatus(address);
  }

  /// 更新时间间隔
  void updateTimeInterval(MSXKlineInterval interval) {
    inLoading = true;
    currentInterval = interval;

    _klineRepository.stopKlineFollow();

    int endTime = (DateTime.now().millisecondsSinceEpoch / 1000).toInt();
    int beginTime = ((currentInterval.dateOffset(DateTime.fromMillisecondsSinceEpoch(endTime * 1000), -maxKline).millisecondsSinceEpoch) / 1000).toInt();

    _klineRepository.startOnChainKlineFollow(
        symbol: address, interval: interval.key(), endTime: endTime, beginTime: beginTime);
    update([onChainKLineUpdate]);
  }

  /// 获取历史 k线 数据
  void getKlineHistory() {
    if (klineDatas?.isNotEmpty ?? false) {
      int endTime = klineDatas?.first.time ?? 0;
      int beginTime = (currentInterval.dateOffset(DateTime.fromMillisecondsSinceEpoch(endTime), -maxKline).millisecondsSinceEpoch);
      _klineRepository.getOnChainKlineHistory(
          symbol: address, interval: currentInterval.key(), endTime: (endTime / 1000).toInt() - 1,
          beginTime: (beginTime / 1000).toInt(), timezone: timeZoneSettingController.timezone);
    }
  }

  /// 改变市场
  void changeSymbol({
    required String newAddress,
    required String newSymbol,
    required String newChain,
  }) {
    if (address != newAddress) {
      address = newAddress;
      symbol.value = newSymbol;
      chain = newChain;
      _clearData();
      refresh();
    }
  }

  /// 刷新
  void refresh() {
    inLoading = true;
    initToken();

    update([onChainKLineUpdate]);
  }

  /// 清理数据
  void _clearData() {
    ticker = null;
    lastPrice = '';
    currentPrice = null;
    tokenDetail.value = null;
    klineDatas = null;
  }

  /// 开始订阅
  void startWsFollow() async {
    stopWsFollow();

    //OnChainPublicWsManager().addListener(this);

    int endTime = (DateTime.now().millisecondsSinceEpoch / 1000).toInt();
    int beginTime = ((currentInterval.dateOffset(DateTime.fromMillisecondsSinceEpoch(endTime * 1000), -maxKline).millisecondsSinceEpoch) / 1000).toInt();

    _klineRepository.startOnChainKlineFollow(
        symbol: address, interval: currentInterval.key(), endTime: endTime, beginTime: beginTime);

    _startTickerFollow();
    _startLatestTradeFollow();
    _wsUpdateTimer = Timer.periodic(Duration(seconds: 1), (time) {
      wsUpdateSignal.toggle();

      lastPrice = ticker?.originPrice.toString() ?? '';
    });

  }

  /// 停止订阅
  void stopWsFollow() {
    _wsUpdateTimer?.cancel();
    _wsUpdateTimer = null;

    _klineRepository.stopKlineFollow();
    _stopTickerFollow();
    _stopLatestTradeFollow();
    //OnChainPublicWsManager().removeListener(this);
  }

  void _startTickerFollow() {
    MSXOnChainTracker.trackUserWebSocketEvent(
      topic: 'OnChainK线页订阅ticker',
      extraData: {
        'address': address,
        'timeZone': timeZoneSettingController.timezone,
      },
    );
    // OnChainPublicWsManager().addChannel(
    //     OnChainPublicTopic(OnChainPublicEvent.ticker, args: [address, timeZoneSettingController.timezone]));
  }

  void _stopTickerFollow() {
    MSXOnChainTracker.trackUserWebSocketEvent(
      topic: 'OnChainK线页取消订阅ticker',
      extraData: {
        'address': address,
        'timeZone': timeZoneSettingController.timezone,
      },
    );
    // OnChainPublicWsManager().removeChannel(
    //     OnChainPublicTopic(OnChainPublicEvent.ticker, args: [address, timeZoneSettingController.timezone]));
  }

  void _startLatestTradeFollow() {
    MSXOnChainTracker.trackUserWebSocketEvent(
      topic: 'OnChainK线页订阅latest',
      extraData: {
        'address': address,
        'timeZone': '没有将timeZone作为订阅参数',      },
    );
    // OnChainPublicWsManager().addChannel(
    //     OnChainPublicTopic(OnChainPublicEvent.latest, args: [address]));
  }

  void _stopLatestTradeFollow() {
    MSXOnChainTracker.trackUserWebSocketEvent(
      topic: 'OnChainK线页取消订阅latest',
      extraData: {
        'address': address,
        'timeZone': '没有将timeZone作为订阅参数',      },
    );
    // OnChainPublicWsManager().removeChannel(
    //     OnChainPublicTopic(OnChainPublicEvent.latest, args: [address]));
  }

  @override
  void didReceiveHistoryKlineDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone}) {
    if (symbol != address) {
      return;
    }
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    _processingKlineData(datas, symbol);
  }

  @override
  void didReceiveKlineDatas(List<KLineEntity> datas,
      {required String symbol, required String interval, required int timezone}) {
    if (symbol != address) {
      return;
    }
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    _processingKlineData(datas, symbol);
    if (datas.isNotEmpty) {
      currentPrice = datas.last.close.toString();
    }
  }

  @override
  void loadKlineDatasFailure() {
    isLoadKlineDataFailure = true;
    inLoading = false;
    update([onChainKLineUpdate]);
  }

  // k线数据处理
  void _processingKlineData(List<KLineEntity> data, String symbol) async {

    final params = await MSXKlineIndicatorPrefs.getAwaitIndicatorSP();
    var mainChartStyle = MainChartStyle();
    var secondaryChartStyle = SecondaryChartStyle();
    mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        mainChartStyle, params.ma, params.ema, params.boll, params.sar);
    secondaryChartStyle = MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
        secondaryChartStyle,
        params.macd,
        params.kdj,
        params.rsi,
        params.wr,
        params.obv,
        params.stochRSI);
    DataUtil.resolveData(data, mainChartStyle, secondaryChartStyle).then(
      (value) {
        klineDatas = value;
        isLoadKlineDataFailure = false;
        inLoading = false;
        update([onChainKLineUpdate]);
      },
    );
  }

  // @override
  // void didReceiveTickerData(
  //     OnChainPublicWsManager manager, MSXOnChainTickerModel data, String address) {
  //   if (address != this.address) {
  //     return;
  //   }
  //
  //   ticker = data;
  //   currentPrice = ticker?.originPrice.toString();
  //
  //   // 更新总的流动性值，图标头部显示的流动性值
  //   update([tickerDataUpdate]);
  //
  //   // 更新流动性列表数据，多个池子
  //   // 根据池子ID刷新对应的流动性池子数据，使用地址作为刷新ID
  //   String poolAddress = ticker?.poolAddress ?? '';
  //   if (poolAddress.isNotEmpty) {
  //     update([poolAddress + singlePoolUpdate]);
  //   }
  // }

}
