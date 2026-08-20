import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_apis/web_socket/stock_web_socket_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';

MSXStocksDataController get stocksDataController {
  if (Get.isRegistered<MSXStocksDataController>()) {
    return Get.find();
  } else {
    return Get.put(MSXStocksDataController(), permanent: true);
  }
}

///获取股票交易对列表的方法 stocksDataController.stockSymbolList()
///查询股票交易对行情数据 stocksDataController.getMarketModel(symbol)
///监听股票交易对列表变化的方法
///stocksDataController.addListenerId(stockSymbolsUpdate, () {});
///
///页面销毁时记得取消监听
///stocksDataController.removeListenerId()
///
class MSXStocksDataController extends GetxController with StockPublicListener {
  static const String stockCurrenciesUpdate = 'stockCurrenciesUpdate';
  static const String stockSymbolsUpdate = 'stockSymbolsUpdate';

  /// 股票币种配置
  MSXCurrencyConfigVersion? _stockCurrencies;

  /// 股票交易对配置
  MSXSpotMarketConfigVersion? _stockSymbolList;

  final Map<String, MSXCurrencyConfig> _cacheStockCurrencies = {};
  final Map<String, MSXSpotMarketConfig> _cacheStockSymbols = {};

  ///聚合了行情和交易对数据的map
  final Map<String, MSXStocksMarketModel> _marketMap = {};

  bool hasSubscribeTicker = false;

  DateTime _lastUpdateTime = DateTime.now();

  bool _isLoading = false;
  StreamSubscription? _appTabSubscription;

  @override
  void onInit() {
    initData();
    _appTabSubscription = eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      //进入首页和行情页刷新自选数据
      if (event.index == 0 || event.index == 1) {
        detectCacheDataIsAvailable();
      }
    });
    Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      // Check if the device is connected to mobile or wifi (not no connection)
      if (!results.contains(ConnectivityResult.none)) {
        hasSubscribeTicker = false;
        StockPublicWsManager()
            .removeChannel(StockPublicTopic(StockPublicEvent.tickers));

        if (_stockCurrencies == null || _stockSymbolList == null) {
          initData();
        } else {
          detectCacheDataIsAvailable();
        }
      }
    });
    // Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
    //   if (result != ConnectivityResult.none) {
    //     hasSubscribeTicker = false;
    //     StockPublicWsManager().removeChannel(StockPublicTopic(StockPublicEvent.tickers));
    //     if (_stockCurrencies == null || _stockSymbolList == null) {
    //       initData();
    //     } else {
    //       detectCacheDataIsAvailable();
    //     }
    //   }
    // });
    StockPublicWsManager().addListener(this);
    super.onInit();
  }

  Future<void> initData() async {
    if (_isLoading) {
      return;
    }
    _isLoading = true;
    updateStockCoinConfig();
    await updateStockSymbolList();
    subscribeTickers();
    favStockController.loadData();
    if (_stockSymbolList != null) {
      _lastUpdateTime = DateTime.now();
    }
    _isLoading = false;
  }

  @override
  void onClose() {
    _appTabSubscription?.cancel();
    super.onClose();
  }

  Future<void> subscribeTickers() async {
    if (!hasSubscribeTicker) {
      //先拉api的全量数据
      List<MSXStocksTicker24h> tickers = await MSXStocksApi.getStocks24HTicker();

      if (tickers.isNotEmpty) {
        hasSubscribeTicker = true;
        for (var ticker in tickers) {
          getMarketModel(ticker.symbol ?? '').ticker.value = ticker;
        }
      }

      //再订阅ws的数据
      StockPublicWsManager()
          .addChannel(StockPublicTopic(StockPublicEvent.tickers));
    }
  }

  Future<void> updateStockCoinConfig() async {
    MSXCurrencyConfigVersion? result =
        await MSXStocksApi.getStockCoinConfig(version: _stockCurrencies?.version);
    if (result != null && (result.currencies?.isNotEmpty ?? false)) {
      _stockCurrencies = result;
      _stockCurrencies!.currencies?.forEach((e) {
        _cacheStockCurrencies[e.currency ?? ''] = e;
      });
      update([stockCurrenciesUpdate]);
    }
  }

  Future<MSXSpotMarketConfigVersion?> updateStockSymbolList() async {
    MSXSpotMarketConfigVersion? result =
        await MSXStocksApi.getStocksSymbolList(version: _stockSymbolList?.version);
    if (result != null && (result.symbols?.isNotEmpty ?? false)) {
      _stockSymbolList = result;
      _stockSymbolList!.symbols?.forEach((e) {
        _cacheStockSymbols[e.symbol ?? ''] = e;
        updateMarketModel(e);
      });
      update([stockSymbolsUpdate]);
    }
    return _stockSymbolList;
  }

  void updateMarketModel(MSXSpotMarketConfig symbol) {
    MSXStocksMarketModel? market = _marketMap[symbol];

    if (market == null) {
      market = MSXStocksMarketModel(symbol);
      _marketMap[symbol.symbol ?? ''] = market;
    } else {
      market.symbol = symbol;
    }
  }

  List<MSXSpotMarketConfig> get stockSymbolList =>
      _stockSymbolList?.symbols ?? [];

  List<MSXCurrencyConfig> get stockCurrencyList =>
      _stockCurrencies?.currencies ?? [];

  MSXCurrencyConfig? getStockCurrency(String currency) {
    return _cacheStockCurrencies[currency];
  }

  /// 根据currencyId获取币种
  MSXCurrencyConfig? getStockWithCurrencyId({required String currencyId}) {
    return _cacheStockCurrencies.values.firstWhere((value) {
      return value.id.toString() == currencyId;
    });
  }

  MSXSpotMarketConfig? getStockSymbol(String symbol) {
    return _cacheStockSymbols[symbol];
  }

  MSXStocksMarketModel getMarketModel(String symbol) {
    return _marketMap[symbol] ??
        MSXStocksMarketModel(MSXSpotMarketConfig(symbol: ''));
  }

  void resetFavStatus() {
    for (var e in _marketMap.values) {
      e.isFavorite.value = false;
    }
  }

  @override
  void didReceiveTickerData(
      StockPublicWsManager manager, MSXStocksTicker24h data, String symbol) {
    getMarketModel(data.symbol ?? '').ticker.value = data;
  }

  @override
  void didReceiveTickersData(
      StockPublicWsManager manager, List<MSXStocksTicker24h> list) {
    for (var ticker in list) {
      MSXStocksMarketModel market = getMarketModel(ticker.symbol ?? '');
      market.ticker.value = ticker;
    }
  }

  void detectCacheDataIsAvailable() {
    if (DateTime.now().difference(_lastUpdateTime).inMinutes > 0) {
      initData();
    }
  }
}
