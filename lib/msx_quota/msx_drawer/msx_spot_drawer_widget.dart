import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_drawer/msx_drawer_index_select.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_history_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_quota/msx_repository/msx_tickers_repo.dart';
import 'package:msx/msx_quota/msx_spot_quota_list.dart';
import 'package:msx/msx_quota/msx_widgets/msx_plate_spot_quota_widget.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota.dart';

class MSXSpotDrawerWidget extends StatefulWidget {
  const MSXSpotDrawerWidget(
      {super.key,
      required this.bizType,
      this.clickSymbolCallback,
      this.tabIndex = 0,
      this.fromPageName});

  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  final String? fromPageName;

  final MSXBizType bizType;

  final int tabIndex;

  @override
  State<MSXSpotDrawerWidget> createState() => MSXSpotDrawerWidgetState();
}

class MSXSpotDrawerWidgetState extends State<MSXSpotDrawerWidget>
    with
        SingleTickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        LifecycleAware,
        LifecycleMixin,
        MSXTickersListener {
  late MSXQuotaRepo _quotaRepository;
  final _spotApiRepository = MSXSpotApiRepository();
  final spotRepository = MSXSpotRepository();
  final _searchRepository = MSXSearchRepository();
  final _spotMarketConfigRepository = MSXSpotMarketConfigRepository();
  List<MSXLeverMarketConfig>? marginMarketConfig;
  late final TextEditingController _controller;
  late final MSXSearchPageViewModal _searchViewModal =
  MSXSearchPageViewModal(_searchRepository, _spotApiRepository);

  late FocusNode _focusNode;

  // 搜索历史数据
  List<MSXHomeSearchHistoryItem> _historyData = [];
  List<MSXSpotMarketConfig>? spotMarketConfig;
  List<MSXSpotTicker24h>? spotTickers;
  List<MSXSearchItemUiData> topHotList = [];
  List<MSXSpotSymbolStar>? _spotFavoriteList;

  //搜索结果杠杆列表
  List<MSXSearchItemUiData> searchResultMarginList = [];

  //搜索结果现货列表
  List<MSXSearchItemUiData> searchResultSpotList = [];


  late MSXTickersRepo _tickersSpotRepository;

  var _isWaitingLoad = true;
  final List<Widget> tabPages = [];
  List<MSXQuotaItemModel> tabList = [];

  List<MSXQuotaItemModel> altsList = [
    // QuotaItemBean(
    //     name: QuotaItemId.bnb.name.toUpperCase(), id: QuotaItemId.bnb.value),
    // QuotaItemBean(
    //     name: QuotaItemId.bitci.name.toUpperCase(),
    //     id: QuotaItemId.bitci.value),
    // QuotaItemBean(
    //     name: QuotaItemId.matic.name.toUpperCase(),
    //     id: QuotaItemId.matic.value),
  ];

  //是否正在输入中
  bool _isInput = false;

  bool inputEmpty = true;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
              margin: const EdgeInsets.fromLTRB(20, 60, 20, 0),
              child: Text(
                widget.bizType == MSXBizType.spot
                    ? context.l10n().flutter_spot
                    : '链上',
                style: context.font18().copyWith(fontWeight: FontWeight.w500),
              )),
          _obtainInputWidget(context),
          Expanded(
              child: Stack(
            children: [
              ...tabPages,
              Visibility(
                  visible: _isWaitingLoad, child: const MSXQuotaShimmerWidget()),
              // widget.bizType == MSXBizType.spot
              //     ? SpotQuota(
              //         tabs: tabList,
              //         initIndex: DrawerIndexSelect.spotInitIndex,
              //         index: 0,
              //         isPopup: true,
              //         indexChangeBlock: (value) {
              //           DrawerIndexSelect.spotInitIndex = value;
              //         },
              //         pages: List.generate(
              //             tabList.length,
              //             (index) => index == altsIndex
              //                 ? SpotQuota(
              //                     tabs: altsList,
              //                     roundRectangle: true,
              //                     isAlts: true,
              //                     index: altsIndex,
              //                     canScroll: false,
              //                     pages: List.generate(
              //                         1,
              //                         (index) => SpotQuotaList(
              //                             isPopup: true,
              //                             index: index,
              //                             bizType: widget.bizType,
              //                             clickSymbolCallback:
              //                                 widget.clickSymbolCallback,
              //                             tabBean: altsList[index])))
              //                 : index == bkIndex
              //                     ? PlateSpotQuota(
              //                         canScroll: false,
              //                         isPopup: true,
              //                         bizType: widget.bizType,
              //                         tabIndex: widget.tabIndex,
              //                         clickSymbolCallback:
              //                             widget.clickSymbolCallback,
              //                       )
              //                     : SpotQuotaList(
              //                         isPopup: true,
              //                         index: index,
              //                         bizType: widget.bizType,
              //                         clickSymbolCallback:
              //                             widget.clickSymbolCallback,
              //                         tabBean: tabList[index])))
              //     : SpotQuota(
              //         tabs: tabList,
              //         initIndex: DrawerIndexSelect.marginInitIndex,
              //         index: 0,
              //         isPopup: true,
              //         indexChangeBlock: (value) {
              //           DrawerIndexSelect.marginInitIndex = value;
              //         },
              //         pages: List.generate(
              //             tabList.length,
              //             (index) => SpotQuotaList(
              //                 isPopup: true,
              //                 index: index,
              //                 bizType: widget.bizType,
              //                 clickSymbolCallback: widget.clickSymbolCallback,
              //                 tabBean: tabList[index])),
              //       ),
              Visibility(
                  visible: _isInput,
                  child: Container(
                    color: context.cvColors().bgFirst,
                    height: double.infinity,
                    child: _controller.text.isEmpty
                        ? _obtainSearchBodyWidget(context)
                        : _searchResult(),
                  )),
            ],
          ))
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _tickersSpotRepository = MSXSpotTickersRepos(delegate: this);
    _quotaRepository = MSXQuotaRepo();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        _isInput = _focusNode.hasFocus;
      });
    });
    eventBus.on<MSXCollectEvent>().listen((event) {
      if (event.page == 'drawer') {
        MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi();
        _fetchDatas();
        _fetchHistoryDatas();
        _fetchFavoriteDatas();
      }
    });
    _controller.addListener(() {
      setState(() {
        inputEmpty = _controller.text.isEmpty;
      });
      _searchTextChange(_controller.text.toLowerCase());
    });
    MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi();
    _fetchDatas();
    _fetchHistoryDatas();
    _fetchFavoriteDatas();
    _requestSpotData();
  }

  Widget _searchResult() {
    return SingleChildScrollView(
      child: widget.bizType == MSXBizType.spot
          ? _listItem(searchResultSpotList, onTap: (item) {
              _searchRepository
                  .traceClick(symbol: item.symbol)
                  .then((value) {});
              FocusScope.of(context).requestFocus(FocusNode());
              bool isEtf = MSXEtfMarketConfigRepository()
                      .getEtfMarketConfig(symbol: item.symbol) !=
                  null;
              MSXSpotTradePrefs.setSpotTradeSymbol(item.symbol,
                  bizType: MSXBizType.spot, isEtf: isEtf);
              widget.clickSymbolCallback?.call(MSXSymbolCallbackModel().get(
                  bizType: widget.bizType, isEtf: isEtf, symbol: item.symbol));
              _saveItem2History(item);
              MSXEventsTrackUtil.track(MSXSearchEvent.transactionPairsClick.name,
                  properties: {
                    'page_name': widget.fromPageName ?? '',
                    'is_self_choose': item.isFavorites,
                    'tradepair_name': item.symbol,
                    'is_search_click': true,
                    'search_keyword': _controller.text,
                  });
            }, searchText: _controller.text.toLowerCase())
          : _listItem(searchResultMarginList, onTap: (item) {
              FocusScope.of(context).requestFocus(FocusNode());
              widget.clickSymbolCallback?.call(MSXSymbolCallbackModel().get(
                  bizType: widget.bizType, isEtf: false, symbol: item.symbol));
              _saveItem2History(item);
            }, searchText: _controller.text.toLowerCase()),
    );
  }

  void _searchTextChange(String text) async {
    MSXEventsTrackUtil.track(MSXSearchEvent.searchClick.name, properties: {
      'page_name': widget.fromPageName ?? '',
      'search_keyword': _controller.text,
    });

    try {
      if (spotMarketConfig != null &&
          spotTickers != null &&
          widget.bizType == MSXBizType.spot) {
        final spotResult = await _searchViewModal.fetchSpotByKeywords(text,
            spotMarketConfigs: spotMarketConfig!, tickers: spotTickers!);
        final newValue = await _searchViewModal.resolveSpotFavoriteData(
                spotResult, _spotFavoriteList) ??
            [];
        setState(() {
          searchResultSpotList = newValue;
        });
        if (searchResultSpotList.isNotEmpty) {
          MSXEventsTrackUtil.track(MSXSearchEvent.searchResult.name, properties: {
            'page_name': widget.fromPageName ?? '',
            'search_keyword': _controller.text,
          });
        } else {
          MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
            'page_name': widget.fromPageName ?? '',
            'search_keyword': _controller.text,
          });
        }
      }

      if (spotMarketConfig != null &&
          spotTickers != null &&
          marginMarketConfig != null &&
          widget.bizType == MSXBizType.lever) {
        final marginResult = await _searchViewModal.fetchMarginByKeywords(text,
            marginMarketConfigs: marginMarketConfig!,
            spotMarketConfigs: spotMarketConfig!,
            tickers: spotTickers!);
        final newValueMargin = await _searchViewModal.resolveSpotFavoriteData(
                marginResult, _spotFavoriteList) ??
            [];
        setState(() {
          searchResultMarginList = newValueMargin;
        });
      }

      setState(() {});
    } catch (e) {
      logger.e(e);
      if (widget.bizType == MSXBizType.spot) {
        MSXEventsTrackUtil.track(MSXSearchEvent.noSearchResult.name, properties: {
          'page_name': widget.fromPageName ?? '',
          'search_keyword': _controller.text,
        });
      }
    }
  }

  Widget _listItem(List<MSXSearchItemUiData> data,
      {required MSXSearchItemCallBack onTap,
        String? searchText,
        bool isTopHot = false}) {
    return ListView.builder(
      itemCount: data.length,
      shrinkWrap: true,
      padding: const EdgeInsets.all(0),
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (BuildContext context, int index) {
        final itemData = data[index];
        return InkWell(
          splashColor: context.cvColors().splashColor,
          highlightColor: context.cvColors().highlightColor,
          onTap: () {
            onTap(itemData);
          },
          child: MSXSearchItem(
            index: index,
            marketType: itemData.marketType,
            marketName: itemData.marketName,
            price: itemData.price,
            ticker: itemData.ticker,
            isFavorites: itemData.isFavorites,
            showHotIcon: itemData.showHotIcon,
            showIndex: itemData.showIndex,
            marginNum: itemData.marginNum,
            desc: itemData.desc,
            searchText: searchText,
            isTopHot: isTopHot,
            isDraw: true,
            favoriteChanged: (t) {
              _searchViewModal
                  .setFavorites(
                  marketType: itemData.marketType,
                  isFavorites: t,
                  symbol: itemData.symbol)
                  .then((value) {
                eventBus.fire(MSXCollectEvent(page: 'spotList'));
              });
              if (!t) {
                _spotFavoriteList?.removeWhere(
                        (element) => element.symbol == itemData.symbol);
              } else {
                if (_spotFavoriteList?.firstWhereOrNull(
                        (element) => element.symbol == itemData.symbol) ==
                    null) {
                  _spotFavoriteList
                      ?.add(MSXSpotSymbolStar(symbol: itemData.symbol));
                }
              }
              _refreshLists();
            },
          ),
        );
      },
    );
  }

  Widget _obtainInputWidget(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              height: 36,
              margin: EdgeInsets.fromLTRB(20, 0, _isInput ? 0 : 20, 0),
              decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(18)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 12,
                  ),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsIconSearch, noDark: true),
                    width: MSXUIConstants.px_16,
                    height: MSXUIConstants.px_16,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcIn),
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  Expanded(
                      child: Container(
                        // constraints: const BoxConstraints(minHeight: 40),
                          alignment: Alignment.centerLeft,
                          child: KeyboardActions(
                            config: buildConfig(
                                context: context, focusNode: _focusNode),
                            child: Center(
                              child: TextField(
                                  controller: _controller,
                                  focusNode: _focusNode,
                                  style: context.font16().copyWith(),
                                  decoration: InputDecoration(
                                      isCollapsed: true,
                                      border: InputBorder.none,
                                      hintText: context.l10n().jc_search,
                                      //输入币种交易对
                                      hintStyle: context.font16().copyWith(
                                        color: context
                                            .cvColors()
                                            .textDisable,
                                      ),
                                      counterText: "")),
                            ),
                          ))),
                  Offstage(
                    offstage: inputEmpty,
                    child: InkWell(
                      onTap: () {
                        _controller.text = "";
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcATop)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Visibility(
            visible: _isInput,
            child: InkWell(
              onTap: () {
                _controller.text = "";
                setState(() {
                  _isInput = false;
                });
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: Container(
                alignment: Alignment.center,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  context.l10n().cancel,
                  style: context.font16(),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _obtainSearchBodyWidget(BuildContext context) {
    return SingleChildScrollView(
      child: Column(children: [
        _historyData.isEmpty
            ? Container()
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: MSXSearchHistoryWidget(
                  data: _historyData,
                  isPopClick: true,
                  bizType: widget.bizType,
                  clickSymbolCallback: widget.clickSymbolCallback,
                  onClear: () {
                    setState(() {
                      _historyData.clear();
                    });
                    _searchRepository.clearSearchBizHistory(widget.bizType);
                  },
                ),
              ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          margin: const EdgeInsets.only(top: 20),
          alignment: Alignment.centerLeft,
          child: Text(
            context.l10n().search_tob_tab,
            style: context.font16().copyWith(fontWeight: MSXFontWeightXT.medium),
          ),
        ),
        _listItem(topHotList, isTopHot: true, onTap: (item) {
          FocusScope.of(context).requestFocus(FocusNode());
          var etfConfig = MSXEtfMarketConfigRepository()
              .getEtfMarketConfig(symbol: item.symbol);
          var modelMap = MSXSymbolCallbackModel().get(
              bizType: widget.bizType,
              isEtf: etfConfig != null,
              symbol: item.symbol);
          MSXSpotTradePrefs.setSpotTradeSymbol(item.symbol,
              bizType: widget.bizType, isEtf: etfConfig != null);
          widget.clickSymbolCallback?.call(modelMap);
        }),
      ]),
    );
  }

  void _saveItem2History(MSXSearchItemUiData item) {
    final sampleItem = _historyData.firstWhereOrNull((element) =>
        element.symbol == item.symbol && element.marketType == item.marketType);
    if (sampleItem != null) {
      _historyData.remove(sampleItem);
    }
    _historyData.insert(
        0,
        MSXHomeSearchHistoryItem(item.marketType, item.symbol, item.marketName,
            item.desc, item.marginNum));
    if (_historyData.length > 8) {
      _historyData = _historyData.getRange(0, 8).toList();
    }
    _searchRepository.saveSearchBizHistory(_historyData, widget.bizType);
    _fetchHistoryDatas();
  }

  void _fetchDatas() async {
    spotMarketConfig = MSXSpotMarketConfigRepository().getAllMarketConfig();
    spotTickers = await spotRepository.tickers24hFromCache();
    final mTopHotList = await _searchViewModal.fetchHotSearchCoins(
        tickers: spotTickers, spotMarketConfigs: spotMarketConfig);

    topHotList = mTopHotList;

    marginMarketConfig = await _spotApiRepository.getMarginMarketConfigList();
    _refreshLists();
  }

  void _fetchHistoryDatas() async {
    try {
      final history =
      await _searchRepository.getSearchBizHistory(widget.bizType);
      final spotMarketConfig =
      await _spotMarketConfigRepository.getSpotMarketConfigFromApi();
      //判断是否在现货市场里
      List<MSXHomeSearchHistoryItem> whileHistory = [];
      if (history != null && history.isNotEmpty) {
        for (var elementHistory in history) {
          var symbolBean = spotMarketConfig.firstOrNullWhere(
                  (element) => element.symbol == elementHistory.symbol);
          if ((symbolBean?.state == MSXSpotMarketState.online ||
              symbolBean?.state == MSXSpotMarketState.offline) &&
              symbolBean?.displayLevel == MSXSpotMarketDisplayLevel.full) {
            if (widget.bizType == MSXBizType.spot) {
              whileHistory.add(elementHistory);
            } else {
              if (MSXLeverMarketConfigRepository().getLeverMarketConfig(
                  symbol: elementHistory.symbol ?? '') !=
                  null) {
                whileHistory.add(elementHistory);
              }
            }
          }
        }
      }
      if (mounted) {
        setState(() {
          _historyData = whileHistory;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _historyData = [];
        });
      }
    }
  }

  /// 请求数据
  void _requestSpotData() async {
    try {
      List list = [];
      if (widget.bizType == MSXBizType.spot) {
        list = await _quotaRepository.obtainPlateList() ?? [];
      }
      _isWaitingLoad = false;
      if (mounted) {
        setState(() {
          tabPages.clear();
          if (widget.bizType == MSXBizType.spot) {
            tabPages.add(_getSpotDrawWidget(list));
          }
          // tabPages.addAll([
          //   // widget.bizType == MSXBizType.lever
          //       // SpotQuota(
          //       //     tabs: tabList,
          //       //     initIndex: DrawerIndexSelect.marginInitIndex,
          //       //     index: 0,
          //       //     isPopup: true,
          //       //     indexChangeBlock: (value) {
          //       //       DrawerIndexSelect.marginInitIndex = value;
          //       //     },
          //       //     pages: List.generate(
          //       //         tabList.length,
          //       //         (index) => SpotQuotaList(
          //       //             isPopup: true,
          //       //             index: index,
          //       //             bizType: widget.bizType,
          //       //             clickSymbolCallback: widget.clickSymbolCallback,
          //       //             tabBean: tabList[index])),
          //         // ),
          // ]);
        });
      }
    } catch (e) {
      logger.e(e);
    }
  }

  Widget _getSpotDrawWidget(List? list) {
    /// 获取板块数据
    var tabList = _quotaRepository.obtainQuotaTabList(context,
        bizType: MSXBizType.spot, isPopup: true);
    for (var element in list ?? []) {
      if (element.plate != null) {
        tabList.add(MSXQuotaItemModel(name: element.plate, id: element.id));
      }
    }
    int altsIndex =
        tabList.indexWhere((element) => element.id == MSXQuotaItemIdEnum.alts.value);
    int bkIndex =
        tabList.indexWhere((element) => element.id == MSXQuotaItemIdEnum.bk.value);
    return MSXSpotQuota(
        tabs: tabList,
        initIndex: MSXDrawerIndexSelect.spotInitIndex,
        index: 0,
        isPopup: true,
        indexChangeBlock: (value) {
          MSXDrawerIndexSelect.spotInitIndex = value;
        },
        pages: List.generate(
            tabList.length,
            (index) => index == altsIndex
                ? MSXSpotQuota(
                    tabs: altsList,
                    roundRectangle: true,
                    isAlts: true,
                    index: altsIndex,
                    canScroll: false,
                    pages: List.generate(
                        1,
                        (index) => MSXSpotQuotaList(
                            isPopup: true,
                            index: index,
                            bizType: widget.bizType,
                            clickSymbolCallback: widget.clickSymbolCallback,
                            tabBean: altsList[index])))
                : index == bkIndex
                    ? MSXPlateSpotQuotaWidget(
                        canScroll: false,
                        isPopup: true,
                        bizType: widget.bizType,
                        tabIndex: widget.tabIndex,
                        clickSymbolCallback: widget.clickSymbolCallback,
                      )
                    : MSXSpotQuotaList(
                        isPopup: true,
                        index: index,
                        bizType: widget.bizType,
                        clickSymbolCallback: widget.clickSymbolCallback,
                        tabBean: tabList[index])));
  }

  void _refreshLists() async {
    final topNew = await _searchViewModal.resolveSpotFavoriteData(
            topHotList, _spotFavoriteList) ??
        [];
    final newSpotSearch = await _searchViewModal.resolveSpotFavoriteData(
            searchResultSpotList, _spotFavoriteList) ??
        [];

    List<MSXSearchItemUiData> newMarginSearch = [];
    try {
      newMarginSearch = await _searchViewModal.resolveSpotFavoriteData(
              searchResultMarginList, _spotFavoriteList) ??
          [];
    } catch (e) {
      logger.e("$e");
    }
    if (mounted) {
      setState(() {
        topHotList = topNew;
        searchResultSpotList = newSpotSearch;
        searchResultMarginList = newMarginSearch;
      });
    }
  }

  void _fetchFavoriteDatas() async {
    try {
      _spotFavoriteList = await MSXQuotaRepo().obtainOptionalList();
      _refreshLists();
    } catch (e) {
      logger.e(e);
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _wsStartFollow();
        if (_controller.text.isNotEmpty) {
          FocusScope.of(context).requestFocus(_focusNode);
        }
        break;
      case LifecycleEvent.invisible:
        _wsStopFollow();
        break;
      default:
    }
  }

  void _wsStopFollow() {
    _tickersSpotRepository.stopTickerFollow();
  }

  void _wsStartFollow() {
    _tickersSpotRepository.startTickerFollow();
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
            '',
            null,
            null,
          );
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
            '',
            null,
            null,
          );
        }
      });
    }
    _refreshLists();
  }

  @override
  void didReceiveFuturesTickersData(
      List<MSXTickerModel> data, MSXKlineMarketType type) {}
}
