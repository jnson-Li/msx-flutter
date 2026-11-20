import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_tab_slide_switcher.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_horizontal_tab_swipe.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_ranking_quote_list.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_min_height.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_rank_status.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
import 'package:msx/msx_quota/msx_quota_product_tab_order.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_countdown_timer_widget.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_new_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import '../../../../main.dart';

class MSXRankingListNew extends StatefulWidget {
  const MSXRankingListNew({super.key});

  @override
  State<MSXRankingListNew> createState() => MSX_RankingListNewState();
}

class MSX_RankingListNewState extends State<MSXRankingListNew>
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
    super.initState();
    _tabController = TabController(
      length: _tabLength,
      vsync: this,
      initialIndex: logic.subTabIndexFor(2).clamp(0, _tabLength - 1).toInt(),
    );
    _tabController.addListener(() {
      // 只写入自己所属的一级页签，不能写到当前一级页签上（一级刚切换时两者可能不同）。
      logic.saveSubTabIndex(2, _tabController.index);
      if (mounted) setState(() {});
    });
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

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          final selectedProduct = msxQuotaProductTabAt(
            _tabController.index,
            showFutures: _showFuturesTab,
          );
          final tabBar = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXRankingMarketTab(
              controller: _tabController,
              nameList: buildMSXQuotaProductTabOrder(
                showFutures: _showFuturesTab,
              ).map((tab) => msxQuotaProductTabLabel(context, tab)).toList(),
            ),
          );
          // 表头始终保留。断网时不放查看更多，加载中和空数据仍保留。
          final hideViewMore = msxHomeRankHidesViewMore(
            tab: selectedProduct,
            spot: logic.newSymbols,
            futures: logic.newContractSymbols,
            rwaSpot: logic.newRwaSpotSymbols,
            rwaFutures: logic.newRwaFuturesSymbols,
            spotFailed: logic.spotRankFailed,
            futuresFailed: logic.futuresRankFailed,
            rwaSpotFailed: logic.rwaSpotRankFailed,
            rwaFuturesFailed: logic.rwaFuturesRankFailed,
          );
          return Column(
            children: [
              tabBar,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MSXRankingListTitleView(),
              ),
              // 二级 Tab 切换时，下方列表左右滑动过渡（与行情页 TabBarView 一致）。
              MSXTabSlideSwitcher(
                index: _tabController.index,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildNewBody(logic, selectedProduct),
              ),
              if (!hideViewMore)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: MSXRankingListViewMore(
                    objId: MSXHomeElementIds.exploreCoinListNewListing,
                    objText: _getViewMoreText(selectedProduct),
                    onTap: () => _openMarketProduct(selectedProduct),
                  ),
                ),
            ],
          );
        });
  }

  /// 两个合约新币按上线时间排。还没返回时显示骨架，返回空列表再显示空态。
  Widget _buildNewBody(
    MSXMarketRankingListController logic,
    MSXQuotaProductTab? selectedProduct,
  ) {
    if (selectedProduct == MSXQuotaProductTab.futures ||
        selectedProduct == MSXQuotaProductTab.rwaFutures) {
      final rwa = selectedProduct == MSXQuotaProductTab.rwaFutures;
      return _buildFuturesNewList(
        logic,
        rwa ? logic.newRwaFuturesSymbols : logic.newContractSymbols,
        rwa: rwa,
      );
    }
    final isRwaSpot = selectedProduct == MSXQuotaProductTab.rwaSpot;
    final symbols = isRwaSpot ? logic.newRwaSpotSymbols : logic.newSymbols;
    final blocked = MSXHomeRankStatus.ifBlocked(
      items: symbols,
      failed: isRwaSpot ? logic.rwaSpotRankFailed : logic.spotRankFailed,
      onRetry: logic.retryHomeMarket,
    );
    if (symbols == null || symbols.isEmpty) {
      return blocked ?? const SizedBox.shrink();
    }
    final marketType =
        isRwaSpot ? MSXKlineMarketType.stock : MSXKlineMarketType.spot;
    final listing = <MSXHomeListWidgetModel>[];
    final upcoming = <MSXHomeListWidgetModel>[];
    final listed = <MSXHomeListWidgetModel>[];
    for (final item in symbols) {
      if (item.isUpcoming == true) {
        upcoming.add(item);
      } else if (item.isListing == true) {
        listing.add(item);
      } else {
        listed.add(item);
      }
    }
    listing.sort((a, b) {
      return (b.listingEndTime ?? 0).compareTo(a.listingEndTime ?? 0);
    });
    return msxRankingListWithMinRows(
      itemCount: symbols.length,
      child: Column(
        children: [
          if (listing.isNotEmpty) ..._buildListing(logic, listing, marketType),
          if (upcoming.isNotEmpty)
            ..._buildUpcoming(logic, upcoming, marketType),
          if (listed.isNotEmpty) _buildSpotList(logic, listed, marketType),
        ],
      ),
    );
  }

  Widget _buildFuturesNewList(
    MSXMarketRankingListController logic,
    List<MSXHomeListWidgetModel>? symbols, {
    required bool rwa,
  }) {
    final blocked = MSXHomeRankStatus.ifBlocked(
      items: symbols,
      failed: rwa ? logic.rwaFuturesRankFailed : logic.futuresRankFailed,
      onRetry: logic.retryHomeMarket,
    );
    if (blocked != null) {
      return blocked;
    }
    return MSXHomeRankingQuoteList(
      items: symbols,
      fiatUnit: logic.fiatUnit,
      isFutures: true,
      klineType: rwa ? MSXKlineMarketType.rwaFutures : MSXKlineMarketType.uType,
      objId: MSXHomeElementIds.exploreCoinListNewListing,
      objText: rwa ? 'New_RWA_Futures' : 'New_Futures',
      onLongPress: (details, item) {
        logic.onSymbolLongPress(
          context: context,
          details: details,
          symbol: item.symbol ?? '',
          isFuture: true,
          isOptionalTab: false,
          market: rwa
              ? MSXHomeRankingMarket.rwaFutures
              : MSXHomeRankingMarket.futures,
        );
      },
    );
  }

  String _getViewMoreText(MSXQuotaProductTab? product) {
    switch (product) {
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

  void _openMarketProduct(MSXQuotaProductTab? product) {
    if (product == MSXQuotaProductTab.spot) {
      eventBus.fire(
        MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: 'all'),
        sticky: true,
      );
    } else if (product == MSXQuotaProductTab.futures) {
      eventBus.fire(
        MSXMarketTabSelectEvent(
            firstTab: 'futures', secondTab: 'U_BASED', thirdTab: 'all'),
        sticky: true,
      );
    } else if (product == MSXQuotaProductTab.rwaSpot ||
        product == MSXQuotaProductTab.rwaFutures) {
      eventBus.fire(
        MSXMarketTabSelectEvent(
          firstTab:
              product == MSXQuotaProductTab.rwaSpot ? 'rwaSpot' : 'rwaFutures',
        ),
        sticky: true,
      );
    }
  }

  Widget _buildSpotList(
    MSXMarketRankingListController logic,
    List<MSXHomeListWidgetModel> newList,
    MSXKlineMarketType marketType,
  ) {
    int length = newList.length;
    return Column(
      children: newList.mapIndexed(
        (index, e) {
          final baseConfig = MSXCurrencyConfigRepository()
              .getCurrencyConfig(currency: e.baseCurrency ?? '');
          final quoteConfig = MSXCurrencyConfigRepository()
              .getCurrencyConfig(currency: e.quoteCurrency ?? '');

          String? convertPrice = MSXAssistPriceRepository()
              .calculateConvertPriceSting(
                  coin: e.quoteCurrency ?? '',
                  amount: e.price ?? '0',
                  fiat: MSXConvertRepository().currency);

          if (convertPrice != null) {
            convertPrice = '${logic.fiatUnit}$convertPrice';
          }

          return MSXRankingListSymbolView(
            symbolName: e.baseDisplayName ??
                baseConfig?.displayName ??
                e.baseCurrency?.toUpperCase() ??
                '',
            closePrice: e.price ?? '--',
            convertPrice: convertPrice ?? '--',
            baseCode: e.baseCurrency,
            quoteName: e.quoteDisplayName ??
                quoteConfig?.displayName ??
                e.quoteCurrency?.toUpperCase() ??
                '',
            logo: e.logo,
            showLogo: true,
            pricePrecision: e.pricePrecision,
            change: e.rate?.toDouble(),
            onLongPressStart: (details) {
              logic.onSymbolLongPress(
                context: context,
                details: details,
                symbol: e.symbol ?? '',
                isFuture: false,
                isOptionalTab: false,
                market: marketType == MSXKlineMarketType.stock
                    ? MSXHomeRankingMarket.rwaSpot
                    : MSXHomeRankingMarket.spot,
              );
            },
            onTap: () {
              // 新币榜 item 点击埋点
              MSXHomeEventsTracker.trackExploreCoinListClick(
                objId: MSXHomeElementIds.exploreCoinListNewListing,
                objText: 'Spot',
                coinType: e.symbol ?? '',
              );
              context.push(MSXRouterManifest.kLineMainPage(
                  type: marketType,
                  symbol: e.symbol ?? '',
                  initPrice: e.price));
            },
          );
        },
      ).toList(),
    );
  }

  List<Widget> _buildUpcoming(
    MSXMarketRankingListController logic,
    List<MSXHomeListWidgetModel> upcoming,
    MSXKlineMarketType marketType,
  ) {
    List<Widget> upcomingWidgets = [
      // Container(
      //   height: 24,
      //   alignment: Alignment.center,
      //   padding: EdgeInsets.symmetric(horizontal: 12),
      //   decoration: BoxDecoration(
      //     color: context.cvColors().bgFirst,
      //     borderRadius: BorderRadius.circular(8),
      //   ),
      //   child: Row(
      //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
      //     children: [
      //       Text(
      //         context.l10n().symbol,
      //         style: context.cvColors().textThird.s10W400,
      //       ),
      //       Text(
      //         context.l10n().home_opening_countdown,
      //         style: context.cvColors().textThird.s10W400,
      //       ),
      //     ],
      //   ),
      // ),
      ...upcoming.mapIndexed((index, element) {
        final baseConfig = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.baseCurrency ?? '');
        final quoteConfig = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.quoteCurrency ?? '');
        return InkWell(
          onTap: () {
            context.push(MSXRouterManifest.kLineMainPage(
              type: marketType,
              symbol: element.symbol ?? '',
            ));
          },
          child: Container(
            height: 60,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: MSXJCNetWorkImage(
                          element.logo ?? '',
                          placeholderWidget: SvgPicture.asset(
                              MsximageAsset.assetSvgMsxIconsCoinDefault),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              element.baseDisplayName ??
                                  baseConfig?.displayName ??
                                  element.baseCurrency?.toUpperCase() ??
                                  '',
                              style: context.cvColors().textFirst.s16W500,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                '/${element.quoteDisplayName ?? quoteConfig?.displayName ?? element.quoteCurrency?.toUpperCase() ?? ''}',
                                style: context.cvColors().textThird.s12W400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MSXUpcomingCountdownNewWidget(
                      endTime: element.upcomingDate ?? 0,
                      complete: () {
                        logic.restartTopMarketFollow();
                      },
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      context.l10n().coming_soon,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      }).toList()
    ];
    return upcomingWidgets;
  }

  List<Widget> _buildListing(
    MSXMarketRankingListController logic,
    List<MSXHomeListWidgetModel> listing,
    MSXKlineMarketType marketType,
  ) {
    List<Widget> listingWidgets = [
      ...listing.mapIndexed((index, element) {
        final baseConfig = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.baseCurrency ?? '');
        final quoteConfig = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.quoteCurrency ?? '');
        return InkWell(
          onTap: () {
            context.push(MSXRouterManifest.kLineMainPage(
              type: marketType,
              symbol: element.symbol ?? '',
            ));
          },
          child: Container(
            height: 60,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: MSXJCNetWorkImage(
                          element.logo ?? '',
                          placeholderWidget: SvgPicture.asset(
                              MsximageAsset.assetSvgMsxIconsCoinDefault),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              element.baseDisplayName ??
                                  baseConfig?.displayName ??
                                  element.baseCurrency?.toUpperCase() ??
                                  '',
                              style: context.cvColors().textFirst.s16W500,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                '/${element.quoteDisplayName ?? quoteConfig?.displayName ?? element.quoteCurrency?.toUpperCase() ?? ''}',
                                style: context.cvColors().textThird.s12W400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MSXUpcomingCountdownNewWidget(
                      endTime: element.listingEndTime ?? 0,
                      complete: () {
                        logic.restartTopMarketFollow();
                      },
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      context.l10n().trade_listing_list_title,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      }).toList()
    ];
    return listingWidgets;
  }
}
