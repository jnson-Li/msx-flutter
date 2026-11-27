import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_kline_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_Routers.dart';

class MSXHomeQuote {
  MSXHomeQuote(this.symbol, this.label, this.isRwa);
  final String symbol;
  final String label;
  final bool isRwa;
  final price = '--'.obs;
  final rate = '--'.obs;
  final negative = false.obs;
  final chart = <MSXKLineModel>[].obs;
}

class MSXHomeHotsCoinController extends GetxController implements MSXTickersListener {
  final quotes = <MSXHomeQuote>[
    MSXHomeQuote('qqq_usdt', 'QQQ.M', true),
    MSXHomeQuote('spy_usdt', 'SPY.M', true),
    MSXHomeQuote('btc_usdt', 'BTC', false),
    MSXHomeQuote('nvda_usdt', 'NVDA.M', true),
  ];
  final _homeRepository = MSXHomeRepository();
  late final MSXSpotTickersRepos _spot = MSXSpotTickersRepos(delegate: this);
  late final MSXSpotTickersRepos _rwa = MSXSpotTickersRepos(delegate: _RwaListener(this), scope: msxRwaSpotTickersScope);
  bool _following = false;
  DateTime? _lastRequestTime;
  int _followGeneration = 0;
  final _received = <String>{};

  @override
  void onInit() {
    super.onInit();
    loadHotCoinKlineData(forceRefresh: true);
  }

  void startWsFollow() {
    if (_following) return;
    _following = true;
    _spot.startTickerFollow();
    _rwa.startTickerFollow();
    final generation = ++_followGeneration;
    _received.clear();
    _loadSnapshots(generation);
  }

  void stopWsFollow() {
    if (!_following) return;
    _following = false;
    _followGeneration++;
    _spot.stopTickerFollow();
    _rwa.stopTickerFollow();
  }

  Future<void> _loadSnapshots(int generation) async {
    for (final rwa in [false, true]) {
      try {
        final symbols = quotes.where((quote) => quote.isRwa == rwa).map((quote) => quote.symbol).toList();
        final data = await MSXSpotRepository().ticker24h(symbols: symbols, assetType: rwa ? msxRwaSpotAssetType : null);
        if (!_following || generation != _followGeneration || data == null) continue;
        applyTickers(data.map((item) => item.toTickerModel()).where((item) => !_received.contains(item.symbol?.toLowerCase())).toList(), rwa: rwa, fromSnapshot: true);
      } catch (error) {
        logger.e('Home ticker snapshot failed: ${error.runtimeType}');
      }
    }
  }

  Future<void> loadHotCoinKlineData({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (_lastRequestTime != null && now.difference(_lastRequestTime!).inSeconds < (forceRefresh ? 10 : 1800)) return;
    _lastRequestTime = now;
    await Future.wait(quotes.map((quote) async {
      try {
        final data = await MSXSentryHomePerformance.instance.observeData(
          'hot_coin_kline', () => _homeRepository.getKline(quote.symbol));
        if (!isClosed && data != null) quote.chart.assignAll(data);
      } catch (error) {
        logger.e('Home chart request failed for ${quote.symbol}: ${error.runtimeType}');
      }
    }));
  }

  void applyTickers(List<MSXTickerModel> data, {required bool rwa, bool fromSnapshot = false}) {
    for (final ticker in data) {
      for (final quote in quotes) {
        if (quote.isRwa != rwa || quote.symbol != ticker.symbol?.toLowerCase()) continue;
        if (!fromSnapshot) _received.add(quote.symbol);
        if (ticker.close != null && ticker.close!.isNotEmpty) quote.price.value = ticker.close!.toIndentString(forceChange: true) ?? ticker.close!;
        final rate = ticker.changeRate;
        if (rate != null && Decimal.tryParse(rate) != null) {
          quote.negative.value = rate.startsWith('-');
          quote.rate.value = '${quote.negative.value ? '' : '+'}${stringToPercentValue(rate)}';
        }
      }
    }
    loadHotCoinKlineData();
  }

  void handleTapSingleHotCoin(BuildContext context, MSXHomeQuote quote) {
    context.push(MSXRouterManifest.kLineMainPage(
      type: quote.isRwa ? MSXKlineMarketType.stock : MSXKlineMarketType.spot,
      symbol: quote.symbol,
      initPrice: quote.price.value,
    ));
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) => applyTickers(data, rwa: false);
  @override
  void didReceiveFuturesTickersData(List<MSXTickerModel> data, MSXKlineMarketType type) {}
  @override
  void onClose() {
    stopWsFollow();
    super.onClose();
  }
}

class _RwaListener implements MSXTickersListener {
  _RwaListener(this.owner);
  final MSXHomeHotsCoinController owner;
  @override
  void didReceiveTickersData(List<MSXTickerModel> data) => owner.applyTickers(data, rwa: true);
  @override
  void didReceiveFuturesTickersData(List<MSXTickerModel> data, MSXKlineMarketType type) {}
}
