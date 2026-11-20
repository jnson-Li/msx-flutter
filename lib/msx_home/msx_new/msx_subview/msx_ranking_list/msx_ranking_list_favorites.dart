import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_horizontal_tab_swipe.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_tab_slide_switcher.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_fav_future_empty_item.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_fav_on_chain_empty_item.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_fav_spot_empty_item.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_fav_stock_empty_item.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_rank_status.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_ranking_quote_list.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_min_height.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_quota/msx_quota_product_tab_order.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_fav_debug.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_icon_widget.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

import '../../../../main.dart';

class MSXRankingListFavorites extends StatefulWidget {
  @override
  State<MSXRankingListFavorites> createState() =>
      MSX_RankingListFavoritesState();
}

class MSX_RankingListFavoritesState extends State<MSXRankingListFavorites>
    with TickerProviderStateMixin {
  late TabController _tabController;
  MSXRankingSubTabRegistry? _subTabRegistry;
  MSXMarketRankingListController logic = Get.find();

  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;
  int get _tabLength =>
      buildMSXQuotaProductTabOrder(showFutures: _showFuturesTab).length;

  @override
  void initState() {
    _tabController = TabController(
        length: _tabLength,
        vsync: this,
        initialIndex: logic.subTabIndexFor(0) >= _tabLength
            ? _tabLength - 1
            : logic.subTabIndexFor(0)); // 避免本地缓存索引超过逻辑中tab长度引发问题
    _tabController.addListener(() {
      // 只写入自己所属的一级页签，不能写到当前一级页签上（一级刚切换时两者可能不同）。
      logic.saveSubTabIndex(0, _tabController.index);
      // tab切换时触发埋点
      _trackFavoritesExposure();
      // 子tab点击埋点
      _trackSubTabClick(_tabController.index);
      setState(() {});
    });

    // 自选列表曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackFavoritesExposure();
    });

    super.initState();
    // 登记二级控制器，外层一级 Tab 左右滑动时先让二级消费。
    _subTabRegistry = MSXRankingSubTabScope.maybeOf(context)
      ?..attach(_tabController);
  }

  @override
  void dispose() {
    _subTabRegistry?.detach(_tabController);
    _tabController.dispose();
    super.dispose();
  }

  /// 自选列表曝光埋点
  void _trackFavoritesExposure() {
    // 只有无用户收藏数据时才上报
    bool hasNoFavorites = false;
    int currentTab = _tabController.index;

    if (currentTab == 0) {
      // Spot tab - 检查是否为空
      hasNoFavorites = logic.isSpotOptionalEmpty;
    } else if (currentTab == 1) {
      // Futures tab - 检查是否为空
      hasNoFavorites = logic.isFutureOptionalEmpty;
      // } else if (currentTab == 2) {
      //   // 股票 tab - 检查是否为空
      //   hasNoFavorites = logic.isStockOptionalEmpty;
      // } else if (currentTab == 2) {
      //   // OnChain tab - 检查是否为空
      //   hasNoFavorites = logic.isOnChainOptionalEmpty;
    }

    // 只有在无收藏数据时才上报埋点
    if (hasNoFavorites) {
      String objText = _getObjTextByTabIndex(_tabController.index);
      MSXHomeEventsTracker.trackExploreCoinListShow(
        objId: MSXHomeElementIds.exploreCoinListFavorite,
        objText: objText,
        buttonName: 'Add_to_Favorites',
      );
    }
  }

  /// 根据tab索引获取obj_text
  String _getObjTextByTabIndex(int index) {
    switch (index) {
      case 0:
        return 'Favorite_Spot';
      case 1:
        return 'Favorite_Futures';
      // case 2:
      //   return 'Favorite_Stock';
      case 2:
        return 'Favorite_OnChain';
      default:
        return 'Favorite_Spot';
    }
  }

  /// 添加到自选按钮点击埋点
  void _trackAddToFavoritesClick() {
    // 根据当前tab获取要添加的币种列表
    List<String> coinList = [];
    int currentTab = _tabController.index;

    if (currentTab == 0) {
      // Spot tab
      coinList = logic.addToOptionalSymbolList;
    } else if (currentTab == 1) {
      // Futures tab
      coinList = logic.addFutureToOptionalSymbolList;
    } else if (currentTab == 2) {
      coinList = logic.addStockToOptionalSymbolList;
    } else if (currentTab == 3) {
      // OnChain tab - 需要从 onChainOptionListData 中获取选中的币种
      coinList = logic.addOnChainToOptionalSymbolList
          .map((item) => item.symbol.symbol)
          .where((symbol) => symbol != null && symbol.isNotEmpty)
          .cast<String>()
          .toList();
    }

    // 将币种列表用逗号连接
    String coinType = coinList.join(',');

    MSXHomeEventsTracker.trackExploreCoinListClick(
      objId: MSXHomeElementIds.exploreCoinListFavorite,
      objText: _getObjTextByTabIndex(_tabController.index),
      buttonName: 'Add_to_Favorites',
      coinType: coinType,
    );
  }

  /// 子tab点击埋点
  void _trackSubTabClick(int index) {
    String objText = _getSubTabTextByIndex(index);

    MSXHomeEventsTracker.trackExploreCoinListClick(
      objId: MSXHomeElementIds.exploreCoinListFavorite,
      objText: objText,
      buttonName: 'SubTabClick',
    );
  }

  /// 根据子tab索引获取obj_text
  String _getSubTabTextByIndex(int index) {
    switch (msxQuotaProductTabAt(index, showFutures: _showFuturesTab)) {
      case MSXQuotaProductTab.spot:
        return 'Spot';
      case MSXQuotaProductTab.futures:
        return 'Futures';
      case MSXQuotaProductTab.rwaSpot:
        return 'RWA_Spot';
      case MSXQuotaProductTab.rwaFutures:
        return 'RWA_Futures';
      case null:
        return 'Spot';
    }
  }

  /// 根据子tab索引获取ViewMore的obj_text
  String _getViewMoreTextByTabIndex(int index) {
    switch (msxQuotaProductTabAt(index, showFutures: _showFuturesTab)) {
      case MSXQuotaProductTab.spot:
        return 'ViewMore_Spot';
      case MSXQuotaProductTab.futures:
        return 'ViewMore_Futures';
      case MSXQuotaProductTab.rwaSpot:
        return 'ViewMore_RWA_Spot';
      case MSXQuotaProductTab.rwaFutures:
        return 'ViewMore_RWA_Futures';
      case null:
        return 'ViewMore_Spot';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MSXRankingMarketTab(
          controller: _tabController,
          nameList: [
            ...buildMSXQuotaProductTabOrder(showFutures: _showFuturesTab)
                .map((tab) => msxQuotaProductTabLabel(context, tab)),
            // context.l10n().home_stocks,
            // context.l10n().on_chain_title_simple
          ],
        )),
        // 二级 Tab 切换时，下方列表左右滑动过渡（与行情页 TabBarView 一致）。
        // 滑动区域通栏，左右 16 的内边距放在每一页内部，滑动时才能到屏幕边缘。
        MSXTabSlideSwitcher(
          index: _tabController.index,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildContent(_tabController.index),
        ),
      ],
    );
  }

  Widget _buildContent(int index) {
    switch (msxQuotaProductTabAt(index, showFutures: _showFuturesTab)) {
      case MSXQuotaProductTab.spot:
        return _buildSpotList();
      case MSXQuotaProductTab.futures:
        return _buildFutureList();
      case MSXQuotaProductTab.rwaSpot:
        return _buildRwaList(isFutures: false);
      case MSXQuotaProductTab.rwaFutures:
        return _buildRwaList(isFutures: true);
      case null:
        return const SizedBox.shrink();
    }
  }

  /// RWA 自选走真实收藏。没有收藏时展示推荐，有收藏时按收藏顺序，价格跟 tickers@rwa。
  Widget _buildRwaList({required bool isFutures}) {
    return GetBuilder<MSXMarketRankingListController>(
      id: MSXMarketRankingListController.rankingListOptionalDataUpdate,
      builder: (logic) {
        final ready = isFutures
            ? logic.rwaFutureFavoriteReady
            : logic.rwaSpotFavoriteReady;
        final isEmpty = isFutures
            ? logic.isRwaFutureOptionalEmpty
            : logic.isRwaSpotOptionalEmpty;
        final count = isFutures
            ? logic.rwaFutureOptionListData.length
            : logic.rwaSpotOptionListData.length;
        final blocked = MSXHomeRankStatus.favoriteBlocked(
          settled: ready,
          failed: isFutures
              ? logic.rwaFutureFavoriteFailed
              : logic.rwaSpotFavoriteFailed,
          hasItems: count > 0,
          onRetry: logic.retryHomeMarket,
        );
        if (blocked != null) {
          return blocked;
        }
        if (isEmpty) {
          return _buildEmptyView(isFutures ? 5 : 4);
        }
        final rows = isFutures
            ? logic.rwaFutureOptionListData
                .map(
                  (item) => MSXHomeListWidgetModel(
                    symbol: item.symbol,
                    logo: item.logo,
                    baseCurrency: item.baseCurrency,
                    quoteCurrency: item.quoteCurrency,
                    price: item.realClose ?? item.close,
                    rate: item.realCr,
                    pricePrecision: item.pricePrecision,
                  ),
                )
                .toList()
            : logic.rwaSpotOptionListData
                .map(
                  (item) => MSXHomeListWidgetModel(
                    symbol: item.symbol,
                    logo: item.logo,
                    baseCurrency: item.baseCurrency,
                    quoteCurrency: item.quoteCurrency,
                    baseDisplayName: item.baseCurrencyDisplayName,
                    quoteDisplayName: item.quoteCurrencyDisplayName,
                    price: item.realClose ?? item.close,
                    rate: item.realCr,
                    pricePrecision: item.pricePrecision,
                  ),
                )
                .toList();
        return Column(
          children: [
            MSXRankingListTitleView(),
            MSXHomeRankingQuoteList(
              items: rows,
              fiatUnit: logic.fiatUnit,
              isFutures: isFutures,
              klineType: isFutures
                  ? MSXKlineMarketType.rwaFutures
                  : MSXKlineMarketType.stock,
              objId: MSXHomeElementIds.exploreCoinListFavorite,
              objText: isFutures ? 'Favorite_RWA_Futures' : 'Favorite_RWA_Spot',
              onLongPress: (details, item) {
                logic.onSymbolLongPress(
                  context: context,
                  details: details,
                  symbol: item.symbol ?? '',
                  isFuture: isFutures,
                  isOptionalTab: true,
                  market: isFutures
                      ? MSXHomeRankingMarket.rwaFutures
                      : MSXHomeRankingMarket.rwaSpot,
                );
              },
            ),
            MSXRankingListViewMore(
              objId: MSXHomeElementIds.exploreCoinListFavorite,
              objText: _getViewMoreTextByTabIndex(_tabController.index),
              onTap: () {
                eventBus.fire(
                  MSXMarketTabSelectEvent(
                    firstTab: isFutures ? 'rwaFutures' : 'rwaSpot',
                  ),
                  sticky: true,
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildSpotList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListOptionalDataUpdate,
        builder: (logic) {
          final blocked = MSXHomeRankStatus.favoriteBlocked(
            settled: logic.spotFavoriteSettled,
            failed: logic.spotFavoriteFailed,
            hasItems: logic.spotOptionListData.isNotEmpty,
            onRetry: logic.retryHomeMarket,
          );
          if (blocked != null) {
            return blocked;
          }
          if (logic.isSpotOptionalEmpty) {
            return _buildEmptyView(0);
          }
          return Column(
              children: [
                MSXRankingListTitleView(),
                ...logic.spotOptionListData.map(
                  (e) {
                    final baseConfig = MSXCurrencyConfigRepository()
                        .getCurrencyConfig(currency: e.baseCurrency ?? '');
                    final quoteConfig = MSXCurrencyConfigRepository()
                        .getCurrencyConfig(currency: e.quoteCurrency ?? '');

                    String? convertPrice = MSXAssistPriceRepository()
                        .calculateConvertPriceSting(
                            coin: e.quoteCurrency ?? '',
                            amount: e.realClose ?? '0',
                            fiat: MSXConvertRepository().currency);

                    if (convertPrice != null) {
                      convertPrice = '${logic.fiatUnit}$convertPrice';
                    }

                    return MSXRankingListSymbolView(
                      symbolName: baseConfig?.displayName ??
                          e.baseCurrency?.toUpperCase() ??
                          '',
                      closePrice: e.close ?? '--',
                      convertPrice: convertPrice ?? '--',
                      baseCode: e.baseCurrency,
                      quoteName: quoteConfig?.displayName ??
                          e.quoteCurrency?.toUpperCase() ??
                          '',
                      logo: e.logo,
                      showLogo: false,
                      change: e.realCr?.toDouble(),
                      objId: MSXHomeElementIds.exploreCoinListFavorite,
                      objText: 'Favorite_Spot',
                      coinType: e.symbol ?? '',
                      onLongPressStart: (details) {
                        logic.onSymbolLongPress(
                          context: context,
                          details: details,
                          symbol: e.symbol ?? '',
                          isFuture: false,
                          isOptionalTab: true,
                        );
                      },
                      onTap: () {
                        context.push(MSXRouterManifest.kLineMainPage(
                            type: MSXKlineMarketType.spot,
                            symbol: e.symbol ?? '',
                            initPrice: e.close));
                      },
                    );
                  },
                ).toList(),
                msxRankingListGapBox(logic.spotOptionListData.length),
                MSXRankingListViewMore(
                  objId: MSXHomeElementIds.exploreCoinListFavorite,
                  objText: _getViewMoreTextByTabIndex(_tabController.index),
                  onTap: () {
                    final product = msxQuotaProductTabAt(
                      _tabController.index,
                      showFutures: _showFuturesTab,
                    );
                    if (product == MSXQuotaProductTab.spot) {
                      eventBus.fire(MSXMarketTabSelectEvent(
                        firstTab: 'quota', secondTab: 'spot', thirdTab: 'all',
                      ), sticky: true);
                    } else if (product == MSXQuotaProductTab.futures) {
                      eventBus.fire(MSXMarketTabSelectEvent(
                        firstTab: 'quota', secondTab: 'futures', thirdTab: 'all',
                      ), sticky: true);
                    } else if (product == MSXQuotaProductTab.rwaSpot ||
                        product == MSXQuotaProductTab.rwaFutures) {
                      eventBus.fire(MSXMarketTabSelectEvent(
                        firstTab: product == MSXQuotaProductTab.rwaSpot
                            ? 'rwaSpot'
                            : 'rwaFutures',
                      ), sticky: true);
                    }
                  },
                ),
              ],
          );
        });
  }

  Widget _buildFutureList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListOptionalDataUpdate,
        builder: (logic) {
          final blocked = MSXHomeRankStatus.favoriteBlocked(
            settled: logic.futureFavoriteSettled,
            failed: logic.futureFavoriteFailed,
            hasItems: logic.futureOptionListData.isNotEmpty,
            onRetry: logic.retryHomeMarket,
          );
          if (blocked != null) {
            return blocked;
          }
          if (logic.isFutureOptionalEmpty) {
            return _buildEmptyView(1);
          }
          return Column(
              children: [
                MSXRankingListTitleView(),
                ...logic.futureOptionListData.map(
                  (e) {
                    String? convertPrice = MSXAssistPriceRepository()
                        .calculateConvertPriceSting(
                            coin: e.quoteCurrency ?? '',
                            amount: e.realClose ?? '0',
                            fiat: MSXConvertRepository().currency);
                    if (convertPrice != null) {
                      convertPrice = '${logic.fiatUnit}$convertPrice';
                    }
                    return MSXRankingListSymbolView(
                      symbolName: e.symbol
                              ?.replaceFirst('_', '')
                              .toUpperCase() ??
                          '${e.baseCurrency?.toUpperCase()}${e.quoteCurrency?.toUpperCase()} ?? ',
                      closePrice: e.close ?? '--',
                      convertPrice: convertPrice ?? '--',
                      baseCode: e.baseCurrency,
                      quoteName: e.quoteCurrency?.toUpperCase(),
                      logo: e.logo,
                      change: e.realCr?.toDouble(),
                      isSpot: false,
                      typeName: context.l10n().futures_perpetual,
                      objId: MSXHomeElementIds.exploreCoinListFavorite,
                      objText: 'Favorite_Futures',
                      coinType: e.symbol ?? '',
                      onLongPressStart: (details) {
                        logic.onSymbolLongPress(
                          context: context,
                          details: details,
                          symbol: e.symbol ?? '',
                          isFuture: true,
                          isOptionalTab: true,
                          contractType: e.contractType,
                          cnName: e.cnName,
                          enName: e.enName,
                        );
                      },
                      onTap: () {
                        context.push(MSXRouterManifest.kLineMainPage(
                            type: MSXKlineMarketType.uType,
                            symbol: e.symbol ?? '',
                            initPrice: e.close));
                      },
                    );
                  },
                ).toList(),
                msxRankingListGapBox(logic.futureOptionListData.length),
                MSXRankingListViewMore(
                  onTap: () {
                    eventBus.fire(
                      MSXMarketTabSelectEvent(
                          firstTab: "quota",
                          secondTab: 'futures',
                          thirdTab: 'all'),
                      sticky: true,
                    );
                  },
                ),
              ],
          );
        });
  }

  Widget _buildStocksList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListStockOptionalDataUpdate,
        builder: (logic) {
          if (!logic.stockDataReady) {
            return MSXRankingListShimmer();
          }

          if (logic.isStockOptionalEmpty) {
            return _buildEmptyView(2);
          }

          return Column(
              children: [
                MSXRankingListTitleView(),
                ...logic.stockOptionListData.map((data) {
                  return Obx(() {
                    final ticker = data.ticker.value;
                    final symbol = data.symbol;

                    final stockName = symbol.displayName?.split('/')[0] ?? '--';
                    final quoteCurrency =
                        symbol.quoteCurrency?.toUpperCase() ?? '';
                    final stocksCodeMarket =
                        '${symbol.baseCurrency?.toUpperCase() ?? ''}.${symbol.market?.toUpperCase()}';

                    String price = ticker?.close ?? '--';

                    return MSXRankingListSymbolView(
                      symbolName: stockName,
                      quoteName: quoteCurrency,
                      closePrice: price,
                      baseCode: symbol.baseCurrency,
                      change: ticker?.changeRate?.toDouble(),
                      stocksCodeMarket: stocksCodeMarket,
                      isSpot: false,
                      isStocks: true,
                      onTap: () {
                        // 跳转到股票K线页面
                        symbol.symbol?.let((self) => context.push(
                              MSXRouterManifest.stockKLineMainPage(
                                  symbol: self),
                            ));
                      },
                    );
                  });
                }).toList(),
                MSXRankingListViewMore(
                  onTap: () {
                    eventBus.fire(
                      MSXMarketTabSelectEvent(
                          firstTab: "quota", secondTab: 'stocks'),
                      sticky: true,
                    );
                  },
                ),
              ],
          );
        });
  }

  Widget _buildOnChainList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.onChainRankingListOptionalDataUpdate,
        builder: (logic) {
          if (!logic.onChainDataReady) {
            return MSXRankingListShimmer();
          }

          if (logic.isOnChainOptionalEmpty) {
            return _buildEmptyView(3);
          }

          return Column(
              children: [
                MSXRankingListTitleView(),
                ...logic.onChainOptionListViewData.map((data) {
                  return Obx(() {
                    MSXOnChainTickerModel? ticker = data.ticker.value;
                    String price =
                        ticker?.displayPrice?.onChainQuantityFormat() ??
                            data.symbol.displayPrice?.onChainQuantityFormat() ??
                            '--';
                    double originPrice = ticker?.originPrice ??
                        data.symbol.latestPriceInUsdF ??
                        0;
                    double? priceChange =
                        ticker?.priceChange ?? data.symbol.priceChange;
                    if (priceChange != null) {
                      priceChange = priceChange / 100;
                    }
                    String? convertPrice = MSXAssistPriceRepository()
                        .calculateConvertPriceSting(
                            coin: 'USDT',
                            amount: originPrice.toString(),
                            fiat: MSXConvertRepository().currency);
                    if (convertPrice != null) {
                      convertPrice =
                          '${logic.fiatUnit}${convertPrice.onChainQuantityFormat()}';
                    }
                    return MSXRankingListSymbolView(
                      symbolName: data.symbol.symbol ?? '',
                      closePrice: price,
                      convertPrice: convertPrice ?? '--',
                      logo: data.symbol.image,
                      change: priceChange,
                      isOnChain: true,
                      nameSuffixWidget:
                          MSXOnChainSymbolIconWidget(data: data.symbol),
                      objId: MSXHomeElementIds.exploreCoinListFavorite,
                      objText: 'Favorite_OnChain',
                      coinType: data.symbol.symbol ?? '',
                      onTap: () {
                        MSXOnChainTracker.trackButtonClick(
                          'OnChain首页自选列表点击代币',
                          extraData: {
                            'symbol': data.symbol.symbol ?? '',
                            'chain': data.symbol.chain ?? '',
                            'address': data.symbol.contractAddress ?? '',
                          },
                        );
                        context.push(
                          MSXRouterManifest.onChainKLineMainPage(
                            symbol: data.symbol.symbol ?? '',
                            chain: data.symbol.chain ?? '',
                            address: data.symbol.contractAddress ?? '',
                          ),
                        );
                      },
                    );
                  });
                }).toList(),
                MSXRankingListViewMore(
                  onTap: () {
                    eventBus.fire(
                      MSXMarketTabSelectEvent(
                          firstTab: "quota",
                          secondTab: 'onChain',
                          thirdTab: 'all'),
                      sticky: true,
                    );
                  },
                ),
              ],
          );
        });
  }

  Widget _buildEmptyView(int tabIndex) {
    // 推荐币网格：与行情自选空态一致，2 列、卡片高 86、间距 8
    const col = 2;
    final screenWidth = MediaQuery.of(context).size.width;
    const hPadding = 0.0;
    const spacing = MSXUIConstants.px_8;
    const fixedHeight = MSXUIConstants.px_86;
    final itemWidth = (screenWidth - 16 * 2 - hPadding * 2 - spacing) / col;
    final aspectRatio = itemWidth / fixedHeight;
    int count;
    if (tabIndex == 0) {
      count = logic.spotOptionListData.length;
    } else if (tabIndex == 1) {
      count = logic.futureOptionListData.length;
    } else if (tabIndex == 2) {
      count = logic.stockOptionListData.length;
    } else if (tabIndex == 3) {
      count = logic.onChainOptionListViewData.length;
    } else if (tabIndex == 4) {
      count = logic.rwaSpotOptionListData.length;
    } else if (tabIndex == 5) {
      count = logic.rwaFutureOptionListData.length;
    } else {
      return const SizedBox.shrink();
    }
    return Column(
        children: [
          const SizedBox(height: 8),
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: col,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: aspectRatio,
            ),
            itemCount: count,
            itemBuilder: (context, index) {
              if (tabIndex == 0) {
                return MSXHomeFavSpotEmptyItem(
                  bean: logic.spotOptionListData[index],
                );
              } else if (tabIndex == 1) {
                return MSXHomeFavFutureEmptyItem(
                  bean: logic.futureOptionListData[index],
                );
              } else if (tabIndex == 4) {
                return MSXHomeFavSpotEmptyItem(
                  bean: logic.rwaSpotOptionListData[index],
                  rwa: true,
                );
              } else if (tabIndex == 5) {
                return MSXHomeFavFutureEmptyItem(
                  bean: logic.rwaFutureOptionListData[index],
                  rwa: true,
                );
              } else if (tabIndex == 2) {
                return MSXHomeFavStockEmptyItem(
                  bean: logic.stockOptionListData[index],
                );
              } else if (tabIndex == 3) {
                return MSXHomeFavOnChainEmptyItem(
                  bean: logic.onChainOptionListViewData[index],
                );
              } else {
                return const SizedBox.shrink();
              }
            },
          ),
          const SizedBox(height: MSXUIConstants.px_16),
          _createMultiAddButton(tabIndex),
          const SizedBox(height: MSXUIConstants.px_16),
        ],
    );
  }

  Widget _createMultiAddButton(int tabIndex) {
    if (tabIndex == 3) {
      return Container(
        margin: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_12,
        ),
        child: GetBuilder<MSXMarketRankingListController>(
            id: MSXMarketRankingListController.multiAddButtonStatusUpdate,
            builder: (c) {
              bool isEnable = c.addOnChainToOptionalSymbolList.isNotEmpty;
              return MSXCommonButton(
                enable: isEnable,
                context.l10n().add_to_custom,
                height: MSXUIConstants.px_40,
                borderRadius: MSXUIConstants.px_20,
                // textStyle: context.cvColors().textInverseMain.s14W500,
                disableBackgroundColor: context.cvColors().bgDisable,
                disableTextColor: context.cvColors().textDisable,
                enableBackgroundColor: context.cvColors().textFirst,
                enableTextColor: context.cvColors().textInverseMain,
                textSize: 14,
                weight: FontWeight.w500,
                onTap: () {
                  favLog("[FavOnChain-Home] 点击一键添加按钮");
                  // 添加到自选按钮点击埋点
                  MSXOnChainTracker.trackButtonClick(
                    'OnChain自选默认一键添加',
                    screenName: '首页',
                    extraData: {
                      'isLogin': MSXUserInfoManager().isLogin(),
                    },
                  );
                  _trackAddToFavoritesClick();
                  logic.multiAddFavorite(tabIndex);
                },
              );
            }),
      );
    } else {
      return InkWell(
        onTap: () {
          // 添加到自选按钮点击埋点
          _trackAddToFavoritesClick();

          if (tabIndex == 1 && MSXUserInfoManager().isLogin()) {
            MSXLoading.show();
            doNextIfFuturesOpened(
              context,
              copyTradeType: MSXCopyTradeType.futures,
              doNext: () {
                logic.multiAddFavorite(tabIndex);
              },
            );
          } else {
            MSXLoading.show();
            logic.multiAddFavorite(tabIndex);
          }
        },
        child: Container(
          width: double.infinity,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.cvColors().btnPrimary,
            borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
          ),
          child: Text(
            context.l10n().add_to_custom,
            style: context.cvColors().textInverseMain.s14W500,
          ),
        ),
      );
    }
  }
}
