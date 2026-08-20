import 'dart:async';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository_new.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_data_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_fav_recommend_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_option_cache_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_quota_prefs.dart';
import 'package:msx/msx_stocks/msx_mixin/msx_fav_stocks_listener_mixin.dart';

class MSXMarketRankingListController extends GetxController
    with MSXFavStocksListenerMixin
    implements MSXTopMarketNewListener {
  static const String homeRankingIndexCacheKey = 'homeRankingIndexCacheKey';

  static const String rankingListBlockUpdate = 'rankingListBlockUpdate';
  static const String rankingListDataUpdate = 'rankingListDataUpdate';
  static const String rankingListHotOnChainDataUpdate =
      'rankingListHotOnChainDataUpdate';
  static const String rankingListOptionalDataUpdate =
      'rankingListOptionalDataUpdate';
  static const String onChainRankingListOptionalDataUpdate =
      'onChainRankingListOptionalDataUpdate';
  static const String multiAddButtonStatusUpdate =
      'multiAddButtonStatusUpdate';


  // 股票自选标识
  static const String rankingListStockOptionalDataUpdate =
      'rankingListStockOptionalDataUpdate';

  static const int newestItemCount = 6;
  static const int maxItemCount = 8;

  MSXMarketRankingListController() {
    _topMarketRepository = MSXTopMarketNewRepository(
      itemCount: maxItemCount, 
      newestItemCount: newestItemCount,
      delegate: this
    );
  }

  bool isDataReady = false;
  List<MSXHomeListWidgetModel>? hotSymbols;
  List<MSXHomeListWidgetModel>? newSymbols;
  List<MSXHomeListWidgetModel>? increaseSymbols;
  List<MSXHomeListWidgetModel>? decreaseSymbols;

  List<MSXHomeListWidgetModel>? hotContractSymbols;
  List<MSXHomeListWidgetModel>? increaseContractSymbols;
  List<MSXHomeListWidgetModel>? decreaseContractSymbols;

  List<MSXOnChainMarketModel> hotOnChainList = [];

  late MSXTopMarketNewRepository _topMarketRepository;

  String fiatUnit = MSXConvertRepository().getLegalTenderUnit();
  StreamSubscription<dynamic>? fiatStreamSubscription;

  List<MSXSpotQuotaListModel> spotOptionListData = [];
  bool isSpotOptionalEmpty = true;
  List<String> addToOptionalSymbolList = [];

  List<MSXFuturesQuotaListBean> futureOptionListData = [];
  bool isFutureOptionalEmpty = true;
  List<String> addFutureToOptionalSymbolList = [];

  List<MSXOnChainMarketModel> _onChainOptionListData = [];
  List<MSXOnChainMarketModel> onChainOptionListViewData = [];
  bool isOnChainOptionalEmpty = true;
  List<MSXOnChainMarketModel> addOnChainToOptionalSymbolList = [];
  bool onChainDataReady = false;

  // 股票自选相关字段
  List<MSXStocksMarketModel> stockOptionListData = [];
  bool isStockOptionalEmpty = true;
  List<String> addStockToOptionalSymbolList = [];
  bool stockDataReady = false;

  int mainTabIndex = 0;
  int subTabIndex = 0;
  double currentHeight = 580;

  bool hasStartTicker = false;

  @override
  void onInit() {
    super.onInit();
    fiatStreamSubscription = eventBus.on<MSXCurrencyEvent>().listen((dynamic) {
      fiatUnit = MSXConvertRepository().getLegalTenderUnit();
      update([
        rankingListDataUpdate,
        rankingListHotOnChainDataUpdate,
        rankingListOptionalDataUpdate,
        onChainRankingListOptionalDataUpdate,
        rankingListStockOptionalDataUpdate
      ]);
    });
  }

  bool hasNewComing() {
    return newSymbols?.firstWhereOrNull((e) => e.isUpcoming ?? false) != null;
  }

  @override
  void onClose() {
    super.onClose();
    fiatStreamSubscription?.cancel();
  }

  @override
  void didReceiveTopMarketData({
    List<MSXHomeListWidgetModel>? up,
    List<MSXHomeListWidgetModel>? down,
    List<MSXHomeListWidgetModel>? hot,
    List<MSXHomeListWidgetModel>? newest,
    List<MSXHomeListWidgetModel>? hotFutures,
    List<MSXHomeListWidgetModel>? upFutures,
    List<MSXHomeListWidgetModel>? downFutures,
  }) {
    hotSymbols = hot;
    newSymbols = newest;
    increaseSymbols = up;
    decreaseSymbols = down;
    hotContractSymbols = hotFutures;
    increaseContractSymbols = upFutures;
    decreaseContractSymbols = downFutures;
    isDataReady = true;
    update([rankingListDataUpdate]);
  }

  void startTopMarketFollow() {
    if (hasStartTicker) {
      stopTopMarketFollow();
    }
    hasStartTicker = true;
    // loadOnChainHotList();
    // loadOnChainFavoritesData();
    // loadStockFavoritesData();
    _topMarketRepository.startTopMarketFollow();
  }

  void stopTopMarketFollow() {
    hasStartTicker = false;
    _topMarketRepository.stopTopMarketFollow();
  }

  @override
  void onFavStockListChanged() {
    // loadStockFavoritesData();
  }

  Future<void> loadOnChainHotList() async {
    Map<String, dynamic> map = {};
    map['pageNum'] = 1;
    map['pageSize'] = maxItemCount;
    map['chain'] = MSXListChainType.all.chainName;
    map['type'] = MSXListType.hot.name;
    map['interval'] = MSXOnChainInterval.hour4.key;

    MSXOnChainQuotaList? result =
        await MSXOnChainQuotaApi.getQuotaLists(map);

    hotOnChainList.clear();
    if (result?.items?.isNotEmpty ?? false) {
      hotOnChainList.addAll(
          MSXOnChainDataManager().mapToMarketList(result!.items ?? []));
    }
    update([rankingListHotOnChainDataUpdate]);
  }

  @override
  void didReceiveHomeSpotFavorites(
      List<MSXSpotQuotaListModel> spotList, bool isSpotEmpty) {
    spotOptionListData = spotList;
    isSpotOptionalEmpty = isSpotEmpty;
    if (isSpotEmpty == true) {
      var addToOptionalList = spotList.map((e) => e.symbol ?? '');
      addToOptionalSymbolList.clear();
      addToOptionalSymbolList.addAll(addToOptionalList);
    }
    update([rankingListOptionalDataUpdate]);
  }

  @override
  void didReceiveHomeFutureFavorites(
      List<MSXFuturesQuotaListBean> futureList, bool isFuturesEmpty) {
    futureOptionListData = futureList;
    isFutureOptionalEmpty = isFuturesEmpty;

    if (isFuturesEmpty == true) {
      var addToOptionalList = futureList.map((e) => e.symbol ?? '');
      addFutureToOptionalSymbolList.clear();
      addFutureToOptionalSymbolList.addAll(addToOptionalList);
    }
    update([rankingListOptionalDataUpdate]);
  }

  Future<void> loadOnChainFavoritesData() async {
    favApiLog("[FavOnChain-Home] 获取自选数据，开始");
    _onChainOptionListData.clear();
    if (MSXUserInfoManager().isLogin()) {
      Map<String, dynamic> map = {};
      map['chain'] = 'all';
      List<MSXOnChainQuotaModel>? result =
          await MSXOnChainQuotaApi.getOptionalQuotaLists(map);
      favApiLog("[FavOnChain-Home] 用户已登录，从接口获取自选数据，result：${result?.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
      if (result?.isNotEmpty ?? false) {
        _onChainOptionListData.clear();
        _onChainOptionListData.addAll(MSXOnChainDataManager()
            .mapToMarketList(result!, isFavorite: true)
            .take(maxItemCount));
      }
    } else {
      // 1. 从本地取出未登录状态下的自选代币数据
      List<MSXOptionalSymbolCacheModel> cacheList = await MSXOnChainQuotaPrefs.getOptionalSymbol();
      favApiLog("[FavOnChain-Home] 未登录，从本地获取自选数据，result：${cacheList.map((e) => "${e.symbol}: ${e.address}").toList().join(', ')}");
      if (cacheList.isNotEmpty) {
        List<Map<String, dynamic>> tokens = [];
        cacheList.take(maxItemCount).forEach((e) {
          Map<String, dynamic> token = e.toJson();
          tokens.add(token);
        });
        List<MSXOnChainQuotaModel>? result = await MSXOnChainQuotaApi.getBatchQuotaLists(
          params: {"tokens": tokens},
        );
        if (result != null && result.isNotEmpty) {
          favApiLog("[FavOnChain-Home] 未登录，通过本地自选数据获取最新的代币信息，result：${result.map((e) => "${e.symbol}: ${e.contractAddress}").toList().join(', ')}");
          _onChainOptionListData.clear();
          _onChainOptionListData.addAll(MSXOnChainDataManager()
              .mapToMarketList(result, isFavorite: true)
              .take(maxItemCount));
        }
      }
    }
    favApiLog("[FavOnChain-Home] 获取自选数据，结束，已添加的自选代币数量为：${_onChainOptionListData.length}");

    if (_onChainOptionListData.isEmpty) {
      favApiLog("[FavOnChain-Home] 开始请求默认推荐的自选代币信息");
      List<MSXOnChainFavRecommendModel> result = await MSXOnChainQuotaApi.getOptionRecommend();
      List<MSXOnChainQuotaModel> wrapperRes = result.map((e) {
        return e.toQuotaModel();
      }).toList();
      if (wrapperRes.isNotEmpty) {
        _onChainOptionListData.addAll(MSXOnChainDataManager().mapToMarketList(
          wrapperRes,
          isFavorite: false,
        ));
      }
      isOnChainOptionalEmpty = true;
      addOnChainToOptionalSymbolList.clear();
      addOnChainToOptionalSymbolList.addAll(_onChainOptionListData);
      favApiLog("[FavOnChain-Home] 推荐的自选代币：${_onChainOptionListData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    } else {
      isOnChainOptionalEmpty = false;
      _onChainOptionListData.forEach((e) {
        e.isFavorite.value = true;
      });
      favApiLog("[FavOnChain-Home] 已添加的自选代币：${_onChainOptionListData.map((e) => "\n${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(', ')}");
    }
    onChainOptionListViewData.clear();
    onChainOptionListViewData.addAll(_onChainOptionListData);
    onChainDataReady = true;
    update([onChainRankingListOptionalDataUpdate]);
  }

  // 股票排行自选数据
  Future<void> loadStockFavoritesData() async {
    try {
      if (stocksDataController.stockSymbolList.isEmpty) {
        // 暂时没有股票交易对列表数据
        stockDataReady = false;
      } else {
        if (favStockController.listData.isNotEmpty) {
          stockOptionListData
            ..clear()
            ..addAll(favStockController.listData.take(maxItemCount));
          isStockOptionalEmpty = false;
        } else {
          if (favStockController.top6StocksData.isNotEmpty) {
            stockOptionListData
              ..clear()
              ..addAll(favStockController.top6StocksData);
            addStockToOptionalSymbolList
              ..clear()
              ..addAll(favStockController.top6StocksData
                  .map((e) => e.symbol.symbol ?? '')
                  .where((s) => s.isNotEmpty));
          }
          isStockOptionalEmpty = true;
        }

        stockDataReady = true;
      }
    } catch (e) {
      stockDataReady = false;
    }

    update([rankingListStockOptionalDataUpdate]);
  }

  Future<void> saveTabIndex(int? mainIndex, int? subIndex) async {
    if (mainIndex != null) {
      this.mainTabIndex = mainIndex;
    }
    if (subIndex != null) {
      this.subTabIndex = subIndex;
    }



    MSXMMKVUtil.setString(homeRankingIndexCacheKey, '$mainTabIndex-$subTabIndex');
  }

  Future<void> initCacheTabIndex() async {


    String? cache = MSXMMKVUtil.getString(
      homeRankingIndexCacheKey,
    );

    if (cache?.isNotEmpty ?? false) {
      List<String> list = cache!.split('-');
      if (list.length == 2) {
        mainTabIndex = int.tryParse(list[0]) ?? 0;
        subTabIndex = int.tryParse(list[1]) ?? 0;
      }
    }
  }

  void multiAddFavorite(int tab) {
    if (tab == 0) {
      if (addToOptionalSymbolList.isNotEmpty) {
        _topMarketRepository.multiAddFavorite(addToOptionalSymbolList, false);
      }
    } else if (tab == 1) {
      if (addFutureToOptionalSymbolList.isNotEmpty) {
        _topMarketRepository.multiAddFavorite(
            addFutureToOptionalSymbolList, true);
      }
    } else if (tab == 2) {
      if (addStockToOptionalSymbolList.isNotEmpty) {
        // _addStockFavorites(addStockToOptionalSymbolList);
      }
    } else if (tab == 3) {
      if (addOnChainToOptionalSymbolList.isNotEmpty) {
        // _addOnChainFavorites();
      }
    }
  }

  // 新增股票批量添加自选方法
  Future<void> _addStockFavorites(List<String> symbols) async {
    try {
      MSXFavStockController stockController = favStockController;
      await stockController.patchAddFavorite(symbols);
      // 重新加载数据
      await loadStockFavoritesData();
    } catch (e) {
    }
  }


  /// 更新一键添加的按钮状态，没有选中的代币时按钮置灰
  void updateMultiAddButtonStatus() {
    update([multiAddButtonStatusUpdate]);
  }

  /// OnChain批量添加自选方法
  Future<void> _addOnChainFavorites() async {
    MSXLoading.show();
    try {
      if (addOnChainToOptionalSymbolList.isNotEmpty) {
        if (MSXUserInfoManager().isLogin()) {
          favLog("[FavOnChain-Home] 已登录，调用api批量添加：${addOnChainToOptionalSymbolList.map((e) => "${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(", ")}");
          List<Map<String, dynamic>> symbols = [];
          addOnChainToOptionalSymbolList.forEach((e) {
            Map<String, dynamic> map = {};
            map['chain'] = e.symbol.chain;
            map['address'] = e.symbol.contractAddress;
            map['symbol'] = e.symbol.symbol;
            symbols.add(map);
          });
          Map<String, dynamic> params = {'items': symbols};
          await MSXOnChainQuotaApi.addOptionList(params);
        } else {
          favLog("[FavOnChain-Home] 未登录，调用api批量添加：${addOnChainToOptionalSymbolList.map((e) => "${e.symbol.symbol}: ${e.symbol.contractAddress}").toList().join(", ")}");
          List<MSXOptionalSymbolCacheModel> symbolList = [];
          addOnChainToOptionalSymbolList.forEach((e) {
            symbolList.add(MSXOptionalSymbolCacheModel.fromQuotaModel(e.symbol));
          });
           MSXOnChainQuotaPrefs.updateOptionalList(symbolList);
        }
        await loadOnChainFavoritesData();
      } else {
        favLog("[FavOnChain-Home] 待批量添加的代币为空");
      }
    } finally {
      MSXLoading.dismiss();
    }
  }

  void _calcHeight() {
    double height = 0;
    double subBarHeight = 40;
    double titleHeight = 24;
    double itemHeight = 52;
    double moreHeight = 36;
    switch (mainTabIndex) {
      case 0:
        height += subBarHeight;
        if (subTabIndex == 0) {
          if (isSpotOptionalEmpty) {
            int row = (spotOptionListData.length / 2).round();
            height += row * (58 + 12);
            height += 40;
            height += 16;
          } else {
            height += titleHeight;
            height += spotOptionListData.length * itemHeight;
            height += moreHeight;
          }
        } else if (subTabIndex == 1) {
          if (isFutureOptionalEmpty) {
            int row = (futureOptionListData.length / 2).round();
            height += row * (58 + 12);
            height += 40;
            height += 16;
          } else {
            height += titleHeight;
            height += futureOptionListData.length * itemHeight;
            height += moreHeight;
          }
        } else if (subTabIndex == 2) {
          // 新增股票自选高度计算
          if (isStockOptionalEmpty) {
            int row = (stockOptionListData.length / 2).round();
            height += row * (58 + 12);
            height += 40;
            height += 16;
          } else {
            height += titleHeight;
            height += stockOptionListData.length * itemHeight;
            height += moreHeight;
          }
        } else {
          if (_onChainOptionListData.isEmpty) {
            height += 110;
            height += 40;
            height += 16;
          } else {
            height += titleHeight;
            height += _onChainOptionListData.length * itemHeight;
            height += moreHeight;
          }
        }
        break;
      case 1:
        height += subBarHeight;
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (hotSymbols?.length ?? 0) * itemHeight;
        } else if (subTabIndex == 1) {
          height += (hotContractSymbols?.length ?? 0) * itemHeight;
        } else {
          height += hotOnChainList.length * itemHeight;
        }
        height += moreHeight;
        break;
      case 2:
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (newSymbols?.length ?? 0) * itemHeight;
        }
        if (newSymbols?.firstWhereOrNull((e) => e.isUpcoming == true) != null) {
          height += 24;
        }

        height += moreHeight;
        break;
      case 3:
        height += subBarHeight;
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (increaseSymbols?.length ?? 0) * itemHeight;
        } else if (subTabIndex == 1) {
          height += (increaseContractSymbols?.length ?? 0) * itemHeight;
        }
        height += moreHeight;
        break;
      case 4:
        height += subBarHeight;
        height += titleHeight;
        if (subTabIndex == 0) {
          height += (decreaseSymbols?.length ?? 0) * itemHeight;
        } else if (subTabIndex == 1) {
          height += (decreaseContractSymbols?.length ?? 0) * itemHeight;
        }
        height += moreHeight;
        break;
    }

    if (currentHeight != height) {
      currentHeight = height;
      update([rankingListBlockUpdate]);
    }
  }
}
