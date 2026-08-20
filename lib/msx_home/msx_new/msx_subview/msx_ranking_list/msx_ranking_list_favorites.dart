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
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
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
  State<MSXRankingListFavorites> createState() => MSX_RankingListFavoritesState();
}

class MSX_RankingListFavoritesState extends State<MSXRankingListFavorites>
    with TickerProviderStateMixin {
  late TabController _tabController;
  MSXMarketRankingListController logic = Get.find();

  final int _tabLength = 2;
  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;

  @override
  void initState() {
    _tabController = TabController(
        length: _tabLength,
        vsync: this,
        initialIndex: logic.subTabIndex >= _tabLength ? _tabLength - 1 : logic.subTabIndex);  // 避免本地缓存索引超过逻辑中tab长度引发问题
    _tabController.addListener(() {
      logic.saveTabIndex(null, _tabController.index);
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
  }

  @override
  void dispose() {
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
    switch (index) {
      case 0:
        return 'Spot';
      case 1:
        return 'Futures';
      case 2:
        return 'OnChain';
      default:
        return 'Spot';
    }
  }

  /// 根据子tab索引获取ViewMore的obj_text
  String _getViewMoreTextByTabIndex(int index) {
    switch (index) {
      case 0:
        return 'ViewMore_Spot';
      case 1:
        return 'ViewMore_Futures';
      case 2:
        return 'ViewMore_OnChain';
      default:
        return 'ViewMore_Spot';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MSXRankingMarketTab(
          controller: _tabController,
          nameList: [
            context.l10n().flutter_spot,
            if (_showFuturesTab) context.l10n().flutter_futures,
            // context.l10n().home_stocks,
            // context.l10n().on_chain_title_simple
          ],
        ),
        _buildContent(_tabController.index),
      ],
    );
  }

  Widget _buildContent(int index) {
    if (index == 0) {
      return _buildSpotList();
    } else {
      return _buildFutureList();
    // } else if (index == 2) {
    //   return _buildStocksList();
    // } else {
    //   return _buildOnChainList();
    }
  }

  Widget _buildSpotList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListOptionalDataUpdate,
        builder: (logic) {
          if (logic.spotOptionListData.isEmpty) {
            return MSXRankingListShimmer();
          }
          if (logic.isSpotOptionalEmpty) {
            return _buildEmptyView(0);
          }
          return Expanded(
            child: Column(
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
                      quoteName: quoteConfig?.displayName ??
                          e.quoteCurrency?.toUpperCase() ??
                          '',
                      logo: e.logo,
                      showLogo: false,
                      change: e.realCr?.toDouble(),
                      objId: MSXHomeElementIds.exploreCoinListFavorite,
                      objText: 'Favorite_Spot',
                      coinType: e.symbol ?? '',
                      onTap: () {
                        context.push(MSXRouterManifest.kLineMainPage(
                            type: MSXKlineMarketType.spot,
                            symbol: e.symbol ?? '',
                            initPrice: e.close));
                      },
                    );
                  },
                ).toList(),
                Spacer(),
                MSXRankingListViewMore(
                  objId: MSXHomeElementIds.exploreCoinListFavorite,
                  objText: _getViewMoreTextByTabIndex(_tabController.index),
                  onTap: () {
                    String tab;
                    if (_tabController.index == 0) {
                      tab = 'spot';
                    } else if (_tabController.index == 1) {
                      tab = 'futures';
                    } else if (_tabController.index == 2) {
                      tab = 'stocks';
                    } else {
                      tab = 'onChain';
                    }
                    eventBus.fire(
                      MSXMarketTabSelectEvent(firstTab: "quota", secondTab: tab, thirdTab: 'all'),
                      sticky: true,
                    );
                  },
                ),
              ],
            ),
          );
        });
  }

  Widget _buildFutureList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListOptionalDataUpdate,
        builder: (logic) {
          if (logic.futureOptionListData.isEmpty) {
            return MSXRankingListShimmer();
          }
          if (logic.isFutureOptionalEmpty) {
            return _buildEmptyView(1);
          }
          return Expanded(
            child: Column(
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
                      symbolName: e.symbol?.replaceFirst('_', '').toUpperCase() ??
                          '${e.baseCurrency?.toUpperCase()}${e.quoteCurrency?.toUpperCase()} ?? ',
                      closePrice: e.close ?? '--',
                      convertPrice: convertPrice ?? '--',
                      logo: e.logo,
                      change: e.realCr?.toDouble(),
                      isSpot: false,
                      typeName: context.l10n().futures_perpetual,
                      objId: MSXHomeElementIds.exploreCoinListFavorite,
                      objText: 'Favorite_Futures',
                      coinType: e.symbol ?? '',
                      onTap: () {
                        context.push(MSXRouterManifest.kLineMainPage(
                            type: MSXKlineMarketType.uType,
                            symbol: e.symbol ?? '',
                            initPrice: e.close));
                      },
                    );
                  },
                ).toList(),
                Spacer(),
                MSXRankingListViewMore(
                  onTap: () {
                    eventBus.fire(
                      MSXMarketTabSelectEvent(firstTab: "quota", secondTab: 'futures', thirdTab: 'all'),
                      sticky: true,
                    );
                  },
                ),
              ],
            ),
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

          return Expanded(
            child: Column(
              children: [
                MSXRankingListTitleView(),
                ...logic.stockOptionListData.map((data) {
                  return Obx(() {
                    final ticker = data.ticker.value;
                    final symbol = data.symbol;

                    final stockName = symbol.displayName?.split('/')[0] ?? '--';
                    final quoteCurrency = symbol.quoteCurrency?.toUpperCase() ?? '';
                    final stocksCodeMarket =  '${symbol.baseCurrency?.toUpperCase() ?? ''}.${symbol.market?.toUpperCase()}';

                    String price = ticker?.close ?? '--';

                    return MSXRankingListSymbolView(
                      symbolName: stockName,
                      quoteName: quoteCurrency,
                      closePrice: price,
                      change: ticker?.changeRate?.toDouble(),
                      stocksCodeMarket: stocksCodeMarket,
                      isSpot: false,
                      isStocks: true,
                      onTap: () {
                        // 跳转到股票K线页面
                        symbol.symbol?.let((self) => context.push(
                          MSXRouterManifest.stockKLineMainPage(symbol: self),
                        ));
                      },
                    );
                  });
                }).toList(),
                const Spacer(),
                MSXRankingListViewMore(
                  onTap: () {
                    eventBus.fire(
                      MSXMarketTabSelectEvent(firstTab: "quota", secondTab: 'stocks'),
                      sticky: true,
                    );
                  },
                ),
              ],
            ),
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

          return Expanded(
            child: Column(
              children: [
                MSXRankingListTitleView(),
                ...logic.onChainOptionListViewData.map((data) {
                  return Obx(() {
                    MSXOnChainTickerModel? ticker = data.ticker.value;
                    String price =
                        ticker?.displayPrice?.onChainQuantityFormat() ?? data.symbol.displayPrice?.onChainQuantityFormat() ?? '--';
                    double originPrice =
                        ticker?.originPrice ?? data.symbol.latestPriceInUsdF ?? 0;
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
                      convertPrice = '${logic.fiatUnit}${convertPrice.onChainQuantityFormat()}';
                    }
                    return MSXRankingListSymbolView(
                      symbolName: data.symbol.symbol ?? '',
                      closePrice: price,
                      convertPrice: convertPrice ?? '--',
                      logo: data.symbol.image,
                      change: priceChange,
                      isOnChain: true,
                      nameSuffixWidget: MSXOnChainSymbolIconWidget(data: data.symbol),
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
                Spacer(),
                MSXRankingListViewMore(
                  onTap: () {
                    eventBus.fire(
                      MSXMarketTabSelectEvent(firstTab: "quota", secondTab: 'onChain', thirdTab: 'all'),
                      sticky: true,
                    );
                  },
                ),
              ],
            ),
          );
        });
  }

  Widget _buildEmptyView(int tabIndex) {
    final col = 2;
    final screenWidth = MediaQuery.of(context).size.width;
    double hPadding = 12;
    double spacing = 12;
    double fixedHeight = 66;
    final itemWidth = (screenWidth - 20 * 2 - hPadding * 2 - spacing) / col;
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
    } else {
      return const SizedBox.shrink();
    }
    return Expanded(
      child: Column(
        children: [
          SizedBox(height: 12,),
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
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
          Spacer(),
          const SizedBox(height: MSXUIConstants.px_16),
          _createMultiAddButton(tabIndex),
          const SizedBox(height: MSXUIConstants.px_16),
        ],
      ),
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
            }
        ),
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
          margin: const EdgeInsets.symmetric(
            horizontal: 12,
          ),
          decoration: BoxDecoration(
            color: context.cvColors().textFirst,
            borderRadius: BorderRadius.circular(40),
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
