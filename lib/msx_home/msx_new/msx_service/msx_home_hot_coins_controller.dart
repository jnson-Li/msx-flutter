import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_kline_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';

import 'package:msx/msx_Routers.dart';

/// 市场配置数据服务
class MSXHomeHotsCoinController extends GetxController
    implements MSXTickersListener {
  late MSXHomeRepository _homeRepository;

  //about websocket
  late MSXQuotaRepo _quotaRepository;
  var listData = <MSXSpotQuotaListModel>[].obs;
  late List<MSXSpotQuotaListModel> displayData;
  late MSXTickersRepo? _tickersRepository;

  /// kline need
  final RxList<MSXKLineModel> solUsdtKlineModel = RxList<MSXKLineModel>([]);
  final RxList<MSXKLineModel> btcUsdtKlineModel = RxList<MSXKLineModel>([]);
  final RxList<MSXKLineModel> ethUsdtKlineModel = RxList<MSXKLineModel>([]);
  DateTime? _lastRequestTime;

  RxString btcClose = '--'.obs;
  RxString btcCr = '--'.obs;
  final btcModel = Rx<MSXSpotQuotaListModel?>(null); // 允许为null

  RxString ethClose = '--'.obs;
  RxString ethCr = '--'.obs;
  final ethModel = Rx<MSXSpotQuotaListModel?>(null); // 允许为null

  RxString solClose = '--'.obs;
  RxString solCr = '--'.obs;
  final solModel = Rx<MSXSpotQuotaListModel?>(null); // 允许为null

  final RxBool isLoading = false.obs;
  bool _isSubscriptWebSocket = false;

  @override
  void onInit() {
    super.onInit();
    _setup();
    loadHotCoinKlineData(forceRefresh: true);
  }

  void _setup() {
    displayData = [
      MSXSpotQuotaListModel(symbol: 'btc_usdt', quoteCurrencyDisplayName: 'BTC'),
      MSXSpotQuotaListModel(symbol: 'eth_usdt', quoteCurrencyDisplayName: 'ETH'),
      MSXSpotQuotaListModel(symbol: 'sol_usdt', quoteCurrencyDisplayName: 'SOL')
    ];
    listData = displayData.obs;
    _tickersRepository = MSXSpotTickersRepos(delegate: this);
    _homeRepository = MSXHomeRepository();
    _quotaRepository = MSXQuotaRepo();
  }

  void startWsFollow() {
    if (_isSubscriptWebSocket) return;
    _tickersRepository?.startTickerFollow();
    _isSubscriptWebSocket =
        _tickersRepository == null ? _isSubscriptWebSocket : true;
  }

  void stopWsFollow() {
    if (_isSubscriptWebSocket == false) return;

    _tickersRepository?.stopTickerFollow();
    _isSubscriptWebSocket =
        _tickersRepository == null ? _isSubscriptWebSocket : false;
  }

  /// 加载市场配置数据
  Future<void> loadHotCoinKlineData({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (forceRefresh == false) {
      if (_lastRequestTime != null &&
          now.difference(_lastRequestTime!).inSeconds < 60 * 30) {
        return;
      } else {
      }
    }

    if (forceRefresh == true &&
        (btcUsdtKlineModel.isNotEmpty &&
            ethUsdtKlineModel.isNotEmpty &&
            solUsdtKlineModel.isNotEmpty)) {
      if (_lastRequestTime != null &&
          now.difference(_lastRequestTime!).inSeconds < 10) {
        return;
      }
    }
    _lastRequestTime = now; // 记录本次请求时间

    try {
      isLoading.value = true;
      // 获取市场配置数据
      //记录一下请求的时间 10秒后才能请求
      // 每条 K 线完成模型写入后再结束数据任务；保留原先三条请求并发执行。
      MSXSentryHomePerformance.instance.observeData('hot_coin_kline',
          () => _homeRepository.getKline('btc_usdt').then((value) {
        if (value != null) {
          btcUsdtKlineModel.clear();
          btcUsdtKlineModel.addAll(value);
        }
      }));

      MSXSentryHomePerformance.instance.observeData('hot_coin_kline',
          () => _homeRepository.getKline('eth_usdt').then((value) {
        if (value != null) {
          ethUsdtKlineModel.clear();
          ethUsdtKlineModel.addAll(value);
        }
      }));
      MSXSentryHomePerformance.instance.observeData('hot_coin_kline',
          () => _homeRepository.getKline('sol_usdt').then((value) {
        if (value != null) {
          solUsdtKlineModel.clear();
          solUsdtKlineModel.addAll(value);
        }
      }));
    } catch (e) { 
      logger.e(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// 刷新数据
  Future<void> refreshHotCoinData() async {
    await loadHotCoinKlineData(forceRefresh: true);
  }

  void handleTapSingleHotCoin(
      BuildContext context, String symbol, String? closePrice) {
    final initPrice = closePrice.isNotNullOrEmpty ? closePrice : '--';
    context.push(MSXRouterManifest.kLineMainPage(
      type: MSXKlineMarketType.spot,
      symbol: symbol,
      initPrice: initPrice,
    ));
  }

  @override
  void onClose() {
    // 清理资源
    _tickersRepository?.stopTickerFollow();
    _tickersRepository = null;
    super.onClose();
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    // TODO: implement didReceiveFuturesTickersData
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) {
    // TODO: implement didReceiveTickersData

    final tmps = ["btc_usdt", "eth_usdt"];
    final result = data
        .filter((item) => tmps.contains(item.symbol?.toLowerCase()))
        .toList();


    _quotaRepository.dealWsTickersDatas(data, listData).then((value) {
      value?.let((self) {
        ///排序
        _quotaRepository
            .sortSpotQuotaList(
          value,
          MSXQuotaSortTypeEnum.none,
          false,
        )
            .then((value) {
          for (var element in value) {
            if (element.symbol == 'btc_usdt') {
              btcClose.value = element.close ?? btcClose.value;
              btcCr.value = element.cr ?? btcCr.value;
              if (element.cr != null) {
                btcModel.value = element;
              }
            } else if (element.symbol == 'eth_usdt') {
              ethClose.value = element.close ?? ethClose.value;
              ethCr.value = element.cr ?? ethCr.value;
              if (element.cr != null) {
                ethModel.value = element;
              }
            } else if (element.symbol == 'sol_usdt') {
              solClose.value = element.close ?? solClose.value;
              solCr.value = element.cr ?? solCr.value;
              if (element.cr != null) {
                solModel.value = element;
              }
            }
            loadHotCoinKlineData();
          }
        });
      });
    }).onError((error, stackTrace) {});
  }
}
