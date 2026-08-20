import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_all/msx_search_all_list.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_all/msx_search_all_section.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_appbar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_history_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_wrapper.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_list.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_list_item_wrapper.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_stocks/msx_search_stocks_list_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_stocks/msx_search_stocks_list_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';

typedef MSXSearchItemCallBack = void Function(MSXSearchItemUiData duration);
typedef MSXSearchOnChainItemCallBack = void Function(MSXOnChainQuotaModel);
typedef MSXSearchStockItemCallBack = void Function(MSXStocksMarketModel);

/// 搜索币种列表
class MSXSearchPage extends StatefulWidget {
  const MSXSearchPage({
    super.key,
    this.fromPageName = '',
    this.controllerTag = 'normal'
  });

  final String fromPageName;
  final String controllerTag;

  @override
  State<MSXSearchPage> createState() => MSXSearchPageState();
}

class MSXSearchPageState extends State<MSXSearchPage>
    with
        TickerProviderStateMixin,
        LifecycleAware,
        LifecycleMixin,
        MSXTickersListener {
  final TextEditingController controller = TextEditingController();
  late TabController _tabControllerSearchResult;

  final spotRepository = MSXSpotRepository();
  final _spotApiRepository = MSXSpotApiRepository();
  final _futuresQuotaRepository = MSXFuturesQuotaRepo();
  final _futuresCoreRepository = MSXFuturesCoreRepository();
  final _searchRepository = MSXSearchRepository();
  final _spotMarketConfigRepository = MSXSpotMarketConfigRepository();
  late MSXTickersRepo _tickersSpotRepository;
  late MSXTickersRepo _tickersFuturesRepository;
  late final MSXSearchPageViewModal _searchViewModal =
      MSXSearchPageViewModal(_searchRepository, _spotApiRepository);

  // 合约的行情数据
  List<MSXFuturesTickerModel>? futuresUTickers;
  List<MSXFuturesTickerModel>? futuresBTickers;
  List<MSXFuturesSymbolModel>? futuresUMarketConfig;

  //搜索结果现货列表
  List<MSXSearchItemUiData> searchResultSpotList = [];

  List<MSXSpotMarketConfig>? spotMarketConfig;
  List<MSXLeverMarketConfig>? marginMarketConfig;

  List<MSXSpotTicker24h>? spotTickers;
  List<MSXSearchItemUiData> topHotList = [];

  List<MSXSpotSymbolStar>? _spotFavoriteList;
  List<MSXSpotSymbolStar>? _futuresFavoriteList;

  List<MSXFuturesSymbolModel>? futuresBMarketConfig;

  // 股票相关
  List<MSXStocksMarketModel> searchResultStocksList = [];
  List<MSXSpotMarketConfig>? stockMarketConfig;

  // 搜索历史数据
  List<MSXHomeSearchHistoryItem> _historyData = [];

  late MSXSearchOnChainController onChainLogic;

  //搜索结果杠杆列表
  List<MSXSearchItemUiData> searchResultMarginList = [];

  //搜索结果合约列表
  List<MSXSearchItemUiData> searchResultFuturesList = [];

  List<String> tabTitles = [];

  void _startWsFollow() {
    _tickersSpotRepository.startTickerFollow();
    _tickersFuturesRepository.startTickerFollow();
  }

  void _stopWsFollow() {
    _tickersSpotRepository.stopTickerFollow();
   _tickersFuturesRepository.stopTickerFollow();
  }

  @override
  void initState() {
    super.initState();
    _tickersSpotRepository = MSXSpotTickersRepos(delegate: this);
    onChainLogic = Get.put(MSXSearchOnChainController(), tag: widget.controllerTag);

    ///todo合约暂时隐藏
    _tickersFuturesRepository =
        MSXFuturesTickersRepo(delegate: this, type: MSXKlineMarketType.uType);
    // _tickersFuturesCoinRepository = FuturesTickersRepository(delegate: this, type: MSXKlineMarketType.cType);
    // _tabController = TabController(length: 2, vsync: this);
    _configTabController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchInitData();
    });
  }


   _configTabBarTitle(){
     tabTitles = [
       context.l10n().all,
       context.l10n().flutter_spot,
     ];
     if (Global.channelConfigModel?.appConfig?.hideFutures == false) {
       tabTitles.add(context.l10n().flutter_futures);
     }
     if (Global.channelConfigModel?.appConfig?.hideStock == false) {
       tabTitles.add(context.l10n().home_stocks);
     }
     if (Global.channelConfigModel?.appConfig?.hideOnChain == false) {
       tabTitles.add(context.l10n().on_chain_title_simple);
     }

   }

   _configTabController(){
    var length = 2;
     if (Global.channelConfigModel?.appConfig?.hideFutures == false) {
       length++;
     }
     if (Global.channelConfigModel?.appConfig?.hideStock == false) {
       length++;
     }
     if (Global.channelConfigModel?.appConfig?.hideOnChain == false) {
       length++;
     }
     _tabControllerSearchResult = TabController(length: length, vsync: this);
   }

  @override
  void dispose() {
    Get.delete<MSXSearchOnChainController>(tag: widget.controllerTag);
    super.dispose();
  }

  void safeSetState(VoidCallback fn) {
    if (!mounted) {
      return;
    }
    setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).requestFocus(FocusNode()),
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: null,
          title: MSXSearchAppbar(
            height: 36,
            needCancel: true,
            controller: controller,
            onCancelTap: () => context.popHybrid(),
            hintText: context.l10n().search_input_hint_new,
            onChanged: (text) => _searchTextChanged(text),
          ),
        ),
        body:
            controller.text.isEmpty ? _buildSearchTop() : _buildSearchResult(),
      ),
    );
  }

  Widget _buildSearchResult() {
    _configTabBarTitle();
    return DefaultTabController(
      length: tabTitles.length,
      child: Container(
        margin: const EdgeInsets.only(left: 4),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TabBar(
                tabAlignment: TabAlignment.start,
                controller: _tabControllerSearchResult,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                labelColor: context.cvColors().textFirst,
                labelStyle: context.cvColors().textFirst.s16W600,
                unselectedLabelColor: context.cvColors().textThird,
                unselectedLabelStyle: context.cvColors().textThird.s16W600,
                isScrollable: true,
                indicator: MSXJCCustomIndicator(radius: 1),
                tabs: tabTitles.map((title) {
                  return Tab(text: title,height: 40);
                }).toList(),
                labelPadding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              ),
            ),
            const SizedBox(height: 1),
            MSXCommonDividerLine(),
            SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                controller: _tabControllerSearchResult,
                children: [
                  _allSearchResult(),
                  _spotSearchResult(),
                  if (Global.channelConfigModel?.appConfig?.hideFutures == false)
                    _futureSearchResult(),
                  if (Global.channelConfigModel?.appConfig?.hideStock == false) _stockSearchResult(),
                  if (Global.channelConfigModel?.appConfig?.hideOnChain == false)_onChainSearchResult(),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _allSearchResult() {
    return GetBuilder<MSXSearchOnChainController>(
      id: MSXSearchOnChainController.onChainQuotaListUpdate,
      tag: widget.controllerTag,
      builder: (logic) {
        if (searchResultSpotList.isEmpty &&
            searchResultFuturesList.isEmpty &&
            searchResultStocksList.isEmpty &&
            logic.listData.isEmpty) {
          return const MSXNoResultWidget();
        }
        return MSXSearchAllList(
          controller: controller,
          sections: [
            if (searchResultSpotList.isNotEmpty)
              MSXSearchResultSection(
                bizType: MSXBizType.spot,
                title: context.l10n().flutter_spot,
                items: searchResultSpotList,
                itemBuilder: (context, itemData) {
                  int index = searchResultSpotList.indexOf(itemData);
                  return MSXSearchItemWrapper(
                    itemData: itemData,
                    index: index,
                    onTap: _spotOnTap,
                    searchText: controller.text,
                    favoriteChanged: _favoriteChangedFunc,
                  );
                },
              ),
            if (searchResultFuturesList.isNotEmpty)
              MSXSearchResultSection(
                bizType: MSXBizType.futures,
                title: context.l10n().flutter_futures,
                items: searchResultFuturesList,
                itemBuilder: (context, itemData) {
                  int index = searchResultFuturesList.indexOf(itemData);
                  return MSXSearchItemWrapper(
                    itemData: itemData,
                    index: index,
                    onTap: _futureOnTap,
                    searchText: controller.text,
                    favoriteChanged: _favoriteChangedFunc,
                  );
                },
              ),
            if (searchResultStocksList.isNotEmpty)
              MSXSearchResultSection(
                bizType: MSXBizType.stock,
                title: context.l10n().home_stocks,
                items: searchResultStocksList.map((stockModel) {
                  return MSXSearchItemUiData(
                    MSXKlineMarketType.stock,
                    stockModel.symbol.symbol ?? '',
                    stockModel.symbol.displayName ?? '',
                    stockModel.ticker.value?.close ?? '--',
                    stockModel.ticker.value?.changeRate?.toDouble(),
                    '',
                    stockModel.isFavorite.value,
                    false,
                    false,
                    0,
                    '',
                    '',
                    '',
                    '',
                  );
                }).toList(),
                itemBuilder: (context, itemData) {
                  return MSXSearchStocksListItemWidget(
                    stocksMarketModel:  searchResultStocksList.firstWhere(
                            (stock) => stock.symbol.symbol == itemData.symbol
                    ),
                    saveItemToHistoryFunc: _saveItemToHistory,
                  );
                },
              ),
            if (Get.isRegistered<MSXSearchOnChainController>(tag: widget.controllerTag) && onChainLogic.listData.isNotEmpty)
              MSXSearchResultSection(
                bizType: MSXBizType.onChain,
                title: context.l10n().on_chain_title_simple,
                chainItems: onChainLogic.listData,
                chainItemBuilder: (context, itemData) {
                  int index = onChainLogic.listData.indexOf(itemData);
                  return MSXSearchOnChainItemWrapper(
                    index: index,
                    itemData: itemData,
                    searchText: controller.text,
                    onChainLogic: onChainLogic,
                    onTap: _chainOnTap,
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _spotSearchResult() {
    if (searchResultSpotList.isEmpty) {
      return const MSXNoResultWidget();
    }
    return _buildListItem(searchResultSpotList, onTap: _spotOnTap);
  }

  // 股票搜索结果页面
  Widget _stockSearchResult() {
    if (searchResultStocksList.isEmpty) {
      return const MSXNoResultWidget();
    }
    return MSXSearchStocksListWidget(searchResultStocksList: searchResultStocksList, saveItemToHistoryFunc: _saveItemToHistory);
  }

  void _spotOnTap(MSXSearchItemUiData item) {
    _searchRepository.traceClick(symbol: item.symbol).then((value) {});
    FocusScope.of(context).requestFocus(FocusNode());
    context.push(MSXRouterManifest.kLineMainPageV2(
      type: item.marketType,
      symbol: item.symbol,
    ));
    _saveItemToHistory(item);
    MSXEventsTrackUtil.track(
      MSXSearchEvent.transactionPairsClick.name,
      properties: {
        'page_name': widget.fromPageName,
        'is_self_choose': item.isFavorites,
        'tradepair_name': item.symbol,
        'is_search_click': true,
        'search_keyword': controller.text,
      },
    );
  }

  Widget _futureSearchResult() {
    if (searchResultFuturesList.isEmpty) {
      return const MSXNoResultWidget();
    }
    return _buildListItem(searchResultFuturesList, onTap: _futureOnTap);
  }

  void _futureOnTap(MSXSearchItemUiData item) {
    FocusScope.of(context).requestFocus(FocusNode());
    context.push(MSXRouterManifest.kLineMainPageV2(
      type: item.marketType,
      symbol: item.symbol,
    ));
    _saveItemToHistory(item);
    MSXEventsTrackUtil.track(
      MSXSearchEvent.transactionPairsClick.name,
      properties: {
        'page_name': widget.fromPageName,
        'is_self_choose': item.isFavorites,
        'tradepair_name': item.symbol,
        'is_search_click': true,
        'search_keyword': controller.text,
      },
    );
  }

  Widget _onChainSearchResult() {
    return MSXSearchOnChainList(
      fromPageName: widget.fromPageName,
      onChainLogic: onChainLogic,
      onTap: _chainOnTap,
      controllerTag: widget.controllerTag,
    );
  }

  void _chainOnTap(data) {
    MSXOnChainTracker.trackButtonClick(
      'OnChain行情搜索列表点击代币',
      extraData: {
        'symbol': data.symbol ?? '',
        'chain': data.chain ?? '',
        'address': data.contractAddress ?? '',
      },
    );
    FocusScope.of(context).requestFocus(FocusNode());
    context.push(
      MSXRouterManifest.onChainKLineMainPage(
        symbol: data.symbol ?? '',
        chain: data.chain ?? '',
        address: data.contractAddress ?? '',
      ),
    );
    MSXSearchItemUiData searchItem = MSXSearchItemUiData(
      MSXKlineMarketType.onChainType,
      data.symbol ?? '',
      data.symbol ?? '',
      data.displayPrice ?? '',
      data.priceChange,
      '',
      false,
      false,
      false,
      0,
      '',
      '',
      data.contractAddress,
      data.chain,
    );
    _saveItemToHistory(searchItem);
    MSXEventsTrackUtil.track(
      MSXSearchEvent.transactionPairsClick.name,
      properties: {
        'page_name': widget.fromPageName,
        'is_self_choose': data.isWatch ?? false,
        'tradepair_name': data.symbol ?? '',
        'is_search_click': true,
        'search_keyword': controller.text,
      },
    );
  }

  Widget _topSearch() {
    return _buildListItem(
      topHotList,
      onTap: (item) {
        FocusScope.of(context).requestFocus(FocusNode());
        context.push(MSXRouterManifest.kLineMainPageV2(
          type: item.marketType,
          symbol: item.symbol,
        ));
      },
    );
  }

  void _fetchData() async {
    spotMarketConfig = MSXSpotMarketConfigRepository().getAllMarketConfig();
    spotTickers = await spotRepository.tickers24hFromCache();
    final mTopHotList = await _searchViewModal.fetchHotSearchCoins(
        tickers: spotTickers, spotMarketConfigs: spotMarketConfig);

    topHotList = mTopHotList;

    marginMarketConfig = await _spotApiRepository.getMarginMarketConfigList();
    _refreshList();
  }

  void _fetchStockData() async {
    stockMarketConfig = stocksDataController.stockSymbolList;
  }

  Widget _buildSearchTop() {
    return Column(children: [
      _historyData.isEmpty
          ? Container()
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXSearchHistoryWidget(
                data: _historyData,
                onClear: () {
                  safeSetState(() {
                    _historyData.clear();
                  });
                  _searchRepository.clearSearchHistory();
                },
              ),
            ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        margin: const EdgeInsets.only(top: 20),
        alignment: Alignment.centerLeft,
        child: Text(
          "🔥${context.l10n().search_tob_tab}",
          style: context.cvColors().textFirst.s16W500,
        ),
      ),
      SizedBox(height: 8),
      Expanded(child: _topSearch()),
    ]);
  }

  Widget _buildListItem(List<MSXSearchItemUiData> data,
      {required MSXSearchItemCallBack onTap}) {
    return ListView.builder(
      itemCount: data.length,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (BuildContext context, int index) {
        final itemData = data[index];
        return MSXSearchItemWrapper(
          itemData: itemData,
          index: index,
          onTap: onTap,
          searchText: controller.text,
          favoriteChanged: _favoriteChangedFunc,
        );
      },
    );
  }

  void _favoriteChangedFunc(MSXSearchItemUiData itemData, bool t) {
    _searchViewModal
        .setFavorites(
            marketType: itemData.marketType,
            isFavorites: t,
            symbol: itemData.symbol)
        .then((value) {
      if (itemData.marketType == MSXKlineMarketType.spot ||
          itemData.marketType == MSXKlineMarketType.margin) {
        eventBus.fire(MSXCollectEvent(page: 'spotList'));
      } else {
        eventBus.fire(MSXCollectEvent(page: 'futureList'));
      }
      _fetchFavoriteData();
    });
    if (itemData.marketType == MSXKlineMarketType.spot ||
        itemData.marketType == MSXKlineMarketType.margin) {
      if (!t) {
        _spotFavoriteList
            ?.removeWhere((element) => element.symbol == itemData.symbol);
      } else {
        if (_spotFavoriteList?.firstWhereOrNull(
                (element) => element.symbol == itemData.symbol) ==
            null) {
          _spotFavoriteList?.add(MSXSpotSymbolStar(symbol: itemData.symbol));
        }
      }
    } else {
      if (!t) {
        _futuresFavoriteList
            ?.removeWhere((element) => element.symbol == itemData.symbol);
      } else {
        if (_futuresFavoriteList?.firstWhereOrNull(
                (element) => element.symbol == itemData.symbol) ==
            null) {
          _futuresFavoriteList?.add(MSXSpotSymbolStar(symbol: itemData.symbol));
        }
      }
    }
    _refreshList();
  }

  void _saveItemToHistory(MSXSearchItemUiData item) {
    final sampleItem = _historyData.firstWhereOrNull((element) =>
        element.symbol == item.symbol && element.marketType == item.marketType);
    if (sampleItem != null) {
      _historyData.remove(sampleItem);
    }
    _historyData.insert(
        0,
        MSXHomeSearchHistoryItem(item.marketType, item.symbol,
            item.marketName, item.desc, item.marginNum,
            chain: item.chain, address: item.contractAddress));
    if (_historyData.length > 8) {
      _historyData = _historyData.getRange(0, 8).toList();
    }
    safeSetState(() {
      _historyData = _historyData;
    });
    _searchRepository.saveSearchHistory(_historyData);
  }

  void _searchTextChanged(String text) async {
    MSXEventsTrackUtil.track(MSXSearchEvent.searchClick.name, properties: {
      'page_name': widget.fromPageName,
      'search_keyword': controller.text,
    });
    try {
      // 现货搜索
      if (spotMarketConfig != null && spotTickers != null) {
        final spotResult = await _searchViewModal.fetchSpotByKeywords(text,
            spotMarketConfigs: spotMarketConfig!, tickers: spotTickers!);
        final newValue = await _searchViewModal.resolveSpotFavoriteData(
                spotResult, _spotFavoriteList) ??
            [];
        safeSetState(() {
          searchResultSpotList = newValue;
        });
      }

      if (spotMarketConfig != null &&
          spotTickers != null &&
          marginMarketConfig != null) {
        final marginResult = await _searchViewModal.fetchMarginByKeywords(text,
            marginMarketConfigs: marginMarketConfig!,
            spotMarketConfigs: spotMarketConfig!,
            tickers: spotTickers!);
        final newValueMargin = await _searchViewModal.resolveSpotFavoriteData(
                marginResult, _spotFavoriteList) ??
            [];
        safeSetState(() {
          searchResultMarginList = newValueMargin;
        });
      }

      // 股票搜索
      if (text.isNotEmpty) {
        final stockResults = _fetchStocksByKeywords(text);
        safeSetState(() {
          searchResultStocksList = stockResults;
        });
      } else {
        safeSetState(() {
          searchResultStocksList = [];
        });
      }

      // 合约搜索
      if (futuresUMarketConfig != null && futuresUTickers != null) {
        final fResult = await _searchViewModal.fetchFuturesByKeywords(text,
            uMarketConfigs: futuresUMarketConfig!, uTickers: futuresUTickers!);
        final newValue = await _searchViewModal.resolveSpotFavoriteData(
                fResult, _futuresFavoriteList) ??
            [];
        safeSetState(() {
          searchResultFuturesList = newValue;
        });
      }

      // 链上搜索
      onChainLogic.keyword = text;
      onChainLogic.loadData(true, widget.fromPageName);

      safeSetState(() {});
      if (searchResultSpotList.isNotEmpty ||
          searchResultFuturesList.isNotEmpty ||
          searchResultStocksList.isNotEmpty) {
        MSXEventsTrackUtil.track(MSXSearchEvent.searchResult.name, properties: {
          'page_name': widget.fromPageName,
          'search_keyword': controller.text,
        });
      } else {
        MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
          'page_name': widget.fromPageName,
          'search_keyword': controller.text,
        });
      }
    } catch (e) {
      MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
        'page_name': widget.fromPageName,
        'search_keyword': controller.text,
      });
    }
  }

  // 股票搜索
  List<MSXStocksMarketModel> _fetchStocksByKeywords(String keyWord) {
    if (keyWord.isBlank) {
      return [];
    }

    final allStocks = stocksDataController.stockSymbolList;
    final filteredStocks = allStocks.where((stock) {
      final symbol = stock.symbol?.toUpperCase() ?? '';
      final displayName = stock.displayName?.toUpperCase() ?? '';
      final baseCurrency = stock.baseCurrency?.toUpperCase() ?? '';
      final searchKey = keyWord.toUpperCase();
      
      return symbol.contains(searchKey) ||
             displayName.contains(searchKey) ||
             baseCurrency.contains(searchKey);
    }).toList();

    final results = <MSXStocksMarketModel>[];
    for (final stock in filteredStocks) {
      if (stock.symbol?.isNotEmpty == true) {
        final marketModel = stocksDataController.getMarketModel(stock.symbol!);
        results.add(marketModel);
      }
    }

    return results;
  }

  void _fetchHistoryData() async {
    try {
      final history = await _searchRepository.getSearchHistory();
      final spotMarketConfig =
          await _spotMarketConfigRepository.getSpotMarketConfigFromApi();
      //判断是否在现货市场里
      List<MSXHomeSearchHistoryItem> whileHistory = [];
      if (history != null && history.isNotEmpty) {
        for (var elementHistory in history) {
          bool isSpot = elementHistory.marketType == MSXKlineMarketType.spot ||
              elementHistory.marketType == MSXKlineMarketType.margin;
          bool isStock = elementHistory.marketType == MSXKlineMarketType.stock;
          
          if (isSpot) {
            var symbolBean = spotMarketConfig.firstOrNullWhere(
                (element) => element.symbol == elementHistory.symbol);
            if ((symbolBean?.state == MSXSpotMarketState.online ||
                    symbolBean?.state == MSXSpotMarketState.offline) &&
                symbolBean?.displayLevel == MSXSpotMarketDisplayLevel.full) {
              if (elementHistory.marketType == MSXKlineMarketType.spot) {
                whileHistory.add(elementHistory);
              } else {
                if (MSXLeverMarketConfigRepository().getLeverMarketConfig(
                        symbol: elementHistory.symbol ?? '') !=
                    null) {
                  whileHistory.add(elementHistory);
                }
              }
            }
          } else if (isStock) {
            // 股票历史记录处理
            whileHistory.add(elementHistory);
          } else if (elementHistory.marketType == MSXKlineMarketType.onChainType) {
            whileHistory.add(elementHistory);
          } else {
            if (elementHistory.marketType == MSXKlineMarketType.uType) {
              var isDisplay = MSXFuturesMarketConfigRepository()
                      .getFuturesMarketConfig(
                          symbol: elementHistory.symbol ?? '', isUFutures: true)
                      ?.isDisplay ??
                  true;
              if (isDisplay) {
                whileHistory.add(elementHistory);
              }
            }
            if (elementHistory.marketType == MSXKlineMarketType.cType) {
              var isDisplay = MSXFuturesMarketConfigRepository()
                      .getFuturesMarketConfig(
                          symbol: elementHistory.symbol ?? '',
                          isUFutures: false)
                      ?.isDisplay ??
                  true;
              if (isDisplay) {
                whileHistory.add(elementHistory);
              }
            }
          }
        }
      }
      safeSetState(() {
        _historyData = whileHistory;
      });
    } catch (e) {
      safeSetState(() {
        _historyData = [];
      });
    }
  }

  void _fetchFuturesData() async {
    futuresUMarketConfig =
        await _futuresCoreRepository.getFuturesUMarketConfigList();
    futuresUTickers =
        await _futuresQuotaRepository.obtainFuturesTickersFromCache(
            typeApi: MSXKlineMarketType.uType.futuresTypeApi());
  }

  void _fetchFavoriteData() async {
    try {
      _futuresFavoriteList = await MSXFuturesQuotaRepo().getOptionalList();
      _spotFavoriteList = await MSXQuotaRepo().obtainOptionalList();
      _refreshList();
    } catch (e) {
    }
  }

  void fetchInitData() {
    if (!mounted) {
      return;
    }
    _fetchData();
    //_fetchStockData();
    _fetchFuturesData();
    _fetchHistoryData();
    _fetchFavoriteData();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.active:
        fetchInitData();
        break;
      case LifecycleEvent.visible:
        _startWsFollow();
        break;
      case LifecycleEvent.invisible:
        _stopWsFollow();
        break;
      default:
    }
  }

  void _refreshList() async {
    final topNew = await _searchViewModal.resolveSpotFavoriteData(
            topHotList, _spotFavoriteList) ??
        [];
    final newSpotSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultSpotList, _spotFavoriteList) ??
        [];

    final newMarginSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultMarginList, _futuresFavoriteList) ??
        [];

    final newFuturesSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultFuturesList, _futuresFavoriteList) ??
        [];
    safeSetState(() {
      topHotList = topNew;
      searchResultSpotList = newSpotSearch;
      searchResultMarginList = newMarginSearch;
      searchResultFuturesList = newFuturesSearch;
    });
  }

  @override
  void didReceiveTickersData(List<MSXTickerModel> data) async {
    spotTickers = await spotRepository.tickers24hFromCache();
    final mTopHotList = await _searchViewModal.fetchHotSearchCoins(
        tickers: spotTickers, spotMarketConfigs: spotMarketConfig);

    topHotList = mTopHotList;

    if (searchResultSpotList.isNotEmpty) {
      searchResultSpotList.forEachIndexed((index, element) {
        final newBean =
            data.firstOrNullWhere((e) => e.symbol == element.symbol);
        if (newBean != null) {
          searchResultSpotList[index] = MSXSearchItemUiData(
              element.marketType,
              element.symbol,
              element.marketName,
              newBean.close ?? element.price,
              newBean.changeRate?.toDouble() ?? element.ticker,
              element.marginNum,
              element.isFavorites,
              element.showIndex,
              element.showHotIcon,
              element.index,
              element.desc,
              element.imgUrl,
              '',
              '');
        }
      });
    }
    if (searchResultMarginList.isNotEmpty) {
      searchResultMarginList.forEachIndexed((index, element) {
        final newBean =
            data.firstOrNullWhere((e) => e.symbol == element.symbol);
        if (newBean != null) {
          searchResultMarginList[index] = MSXSearchItemUiData(
              element.marketType,
              element.symbol,
              element.marketName,
              newBean.close ?? element.price,
              newBean.changeRate?.toDouble() ?? element.ticker,
              element.marginNum,
              element.isFavorites,
              element.showIndex,
              element.showHotIcon,
              element.index,
              element.desc,
              element.imgUrl,
              '',
              '');
        }
      });
    }
    _refreshList();
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {
    if (searchResultFuturesList.isNotEmpty) {
      searchResultFuturesList.forEachIndexed((index, element) {
        final newBean = data.firstOrNullWhere((e) =>
            e.symbol == element.symbol &&
            type.value == element.marketType.value);
        if (newBean != null) {
          searchResultFuturesList[index] = MSXSearchItemUiData(
              element.marketType,
              element.symbol,
              element.marketName,
              newBean.close ?? element.price,
              newBean.changeRate?.toDouble() ?? element.ticker,
              element.marginNum,
              element.isFavorites,
              element.showIndex,
              element.showHotIcon,
              element.index,
              element.desc,
              element.imgUrl,
              '',
              '');
        }
      });
    }
  }
}
