import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_horizontal_tab_swipe.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_tab_slide_switcher.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_rank_status.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_home_ranking_quote_list.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_min_height.dart';
import 'package:msx/msx_quota/msx_quota_product_tab_order.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_icon_widget.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

import '../../../../main.dart';

class MSXRankingListHot extends StatefulWidget {
  @override
  State<MSXRankingListHot> createState() => MSX_RankingListHotState();
}

class MSX_RankingListHotState extends State<MSXRankingListHot>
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
        initialIndex: logic.subTabIndexFor(1) >= _tabLength
            ? _tabLength - 1
            : logic.subTabIndexFor(1));
    _tabController.addListener(() {
      // 只写入自己所属的一级页签，不能写到当前一级页签上（一级刚切换时两者可能不同）。
      logic.saveSubTabIndex(1, _tabController.index);
      // 子tab点击埋点
      _trackSubTabClick(_tabController.index);
      setState(() {});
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

  /// 子tab点击埋点
  void _trackSubTabClick(int index) {
    String objText = _getSubTabTextByIndex(index);

    MSXHomeEventsTracker.trackExploreCoinListClick(
      objId: MSXHomeElementIds.exploreCoinListHot,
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
            // context.l10n().on_chain_title_simple
          ],
        )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MSXRankingListTitleView(),
        ),
        // 二级 Tab 切换时，下方列表左右滑动过渡（与行情页 TabBarView 一致）。
        // 滑动区域通栏，左右 16 的内边距放在每一页内部，滑动时才能到屏幕边缘。
        MSXTabSlideSwitcher(
          index: _tabController.index,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildContent(_tabController.index),
        ),
        GetBuilder<MSXMarketRankingListController>(
          id: MSXMarketRankingListController.rankingListDataUpdate,
          builder: (logic) {
            if (_hidesViewMore(logic)) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXRankingListViewMore(
          objId: MSXHomeElementIds.exploreCoinListHot,
          objText: _getViewMoreTextByTabIndex(_tabController.index),
          onTap: () {
            final selectedProduct = msxQuotaProductTabAt(
              _tabController.index,
              showFutures: _showFuturesTab,
            );
            if (selectedProduct == MSXQuotaProductTab.spot) {
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: 'all'),
                sticky: true,
              );
            } else if (selectedProduct == MSXQuotaProductTab.futures) {
              eventBus.fire(
                MSXMarketTabSelectEvent(
                    firstTab: 'futures', secondTab: 'U_BASED', thirdTab: 'all'),
                sticky: true,
              );
            } else {
              eventBus.fire(
                MSXMarketTabSelectEvent(
                  firstTab: selectedProduct == MSXQuotaProductTab.rwaSpot
                      ? 'rwaSpot'
                      : 'rwaFutures',
                ),
                sticky: true,
              );
            }
          },
        ));
          },
        ),
      ],
    );
  }

  /// 当前二级市场断网时不展示查看更多。
  bool _hidesViewMore(MSXMarketRankingListController logic) {
    return msxHomeRankHidesViewMore(
      tab: msxQuotaProductTabAt(
        _tabController.index,
        showFutures: _showFuturesTab,
      ),
      spot: logic.hotSymbols,
      futures: logic.hotContractSymbols,
      rwaSpot: logic.hotRwaSpotSymbols,
      rwaFutures: logic.hotRwaFuturesSymbols,
      spotFailed: logic.spotRankFailed,
      futuresFailed: logic.futuresRankFailed,
      rwaSpotFailed: logic.rwaSpotRankFailed,
      rwaFuturesFailed: logic.rwaFuturesRankFailed,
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

  /// RWA 热门和币币热门同一行组件。现货按成交额，合约按 HOT 标签，价格走各自的 tickers。
  Widget _buildRwaList({required bool isFutures}) {
    return GetBuilder<MSXMarketRankingListController>(
      id: MSXMarketRankingListController.rankingListDataUpdate,
      builder: (logic) {
        return MSXHomeRankingQuoteList(
          items: isFutures
              ? logic.hotRwaFuturesSymbols
              : logic.hotRwaSpotSymbols,
          failed: isFutures ? logic.rwaFuturesRankFailed : logic.rwaSpotRankFailed,
          onRetry: logic.retryHomeMarket,
          fiatUnit: logic.fiatUnit,
          isFutures: isFutures,
          klineType: isFutures
              ? MSXKlineMarketType.rwaFutures
              : MSXKlineMarketType.stock,
          objId: MSXHomeElementIds.exploreCoinListHot,
          objText: isFutures ? 'Hot_RWA_Futures' : 'Hot_RWA_Spot',
          onLongPress: (details, item) {
            logic.onSymbolLongPress(
              context: context,
              details: details,
              symbol: item.symbol ?? '',
              isFuture: isFutures,
              isOptionalTab: false,
              market: isFutures
                  ? MSXHomeRankingMarket.rwaFutures
                  : MSXHomeRankingMarket.rwaSpot,
            );
          },
        );
      },
    );
  }

  Widget _buildSpotList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          final blocked = MSXHomeRankStatus.ifBlocked(
            items: logic.hotSymbols,
            failed: logic.spotRankFailed,
            onRetry: logic.retryHomeMarket,
          );
          if (blocked != null) {
            return blocked;
          }
          return Column(
            children: logic.hotSymbols!.map(
              (e) {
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
                  symbolName: baseConfig?.displayName ??
                      e.baseCurrency?.toUpperCase() ??
                      '',
                  closePrice: e.price,
                  convertPrice: convertPrice ?? '--',
                  baseCode: e.baseCurrency,
                  quoteName: quoteConfig?.displayName ??
                      e.quoteCurrency?.toUpperCase() ??
                      '',
                  pricePrecision: e.pricePrecision,
                  logo: e.logo,
                  change: e.rate?.toDouble(),
                  objId: MSXHomeElementIds.exploreCoinListHot,
                  objText: 'Hot_Spot',
                  coinType: e.symbol ?? '',
                  onLongPressStart: (details) {
                    logic.onSymbolLongPress(
                      context: context,
                      details: details,
                      symbol: e.symbol ?? '',
                      isFuture: false,
                      isOptionalTab: false,
                    );
                  },
                  onTap: () {
                    context.push(MSXRouterManifest.kLineMainPage(
                        type: MSXKlineMarketType.spot,
                        symbol: e.symbol ?? '',
                        initPrice: e.price));
                  },
                );
              },
            ).map<Widget>((view) => view).toList()
              ..add(msxRankingListGapBox(logic.hotSymbols!.length)),
          );
        });
  }

  Widget _buildFutureList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          final blocked = MSXHomeRankStatus.ifBlocked(
            items: logic.hotContractSymbols,
            failed: logic.futuresRankFailed,
            onRetry: logic.retryHomeMarket,
          );
          if (blocked != null) {
            return blocked;
          }
          return Column(
            children: logic.hotContractSymbols!.map(
              (e) {
                String? convertPrice = MSXAssistPriceRepository()
                    .calculateConvertPriceSting(
                        coin: e.quoteCurrency ?? '',
                        amount: e.price ?? '0',
                        fiat: MSXConvertRepository().currency);
                if (convertPrice != null) {
                  convertPrice = '${logic.fiatUnit}$convertPrice';
                }
                return MSXRankingListSymbolView(
                  symbolName: e.symbol?.replaceFirst('_', '').toUpperCase() ??
                      '${e.baseCurrency?.toUpperCase()}${e.quoteCurrency?.toUpperCase()} ?? ',
                  closePrice: e.price ?? '--',
                  convertPrice: convertPrice ?? '--',
                  baseCode: e.baseCurrency,
                  quoteName: e.quoteCurrency?.toUpperCase(),
                  logo: e.logo,
                  change: e.rate?.toDouble(),
                  isSpot: false,
                  pricePrecision: e.pricePrecision,
                  typeName: context.l10n().futures_perpetual,
                  objId: MSXHomeElementIds.exploreCoinListHot,
                  objText: 'Hot_Futures',
                  coinType: e.symbol ?? '',
                  onLongPressStart: (details) {
                    logic.onSymbolLongPress(
                      context: context,
                      details: details,
                      symbol: e.symbol ?? '',
                      isFuture: true,
                      isOptionalTab: false,
                    );
                  },
                  onTap: () {
                    context.push(MSXRouterManifest.kLineMainPage(
                        type: MSXKlineMarketType.uType,
                        symbol: e.symbol ?? '',
                        initPrice: e.price));
                  },
                );
              },
            ).map<Widget>((view) => view).toList()
              ..add(msxRankingListGapBox(logic.hotContractSymbols!.length)),
          );
        });
  }

  Widget _buildOnChainList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListHotOnChainDataUpdate,
        builder: (logic) {
          if (logic.hotOnChainList.isEmpty) {
            return MSXRankingListShimmer();
          }

          return Column(
            children: logic.hotOnChainList.map((data) {
              return Obx(() {
                MSXOnChainTickerModel? ticker = data.ticker.value;
                String price = ticker?.displayPrice?.onChainQuantityFormat() ??
                    data.symbol.displayPrice?.onChainQuantityFormat() ??
                    '--';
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
                  convertPrice =
                      '${logic.fiatUnit}${convertPrice.onChainQuantityFormat()}';
                }
                return MSXRankingListSymbolView(
                  symbolName: data.symbol.symbol ?? '',
                  closePrice: price ?? '--',
                  convertPrice: convertPrice ?? '--',
                  logo: data.symbol.image,
                  change: priceChange,
                  isOnChain: true,
                  nameSuffixWidget:
                      MSXOnChainSymbolIconWidget(data: data.symbol),
                  objId: MSXHomeElementIds.exploreCoinListHot,
                  objText: 'Hot_OnChain',
                  coinType: data.symbol.symbol ?? '',
                  logoWidget: Container(
                    margin: const EdgeInsets.only(right: 12),
                    child: MSXOnChainSymbolAvatarWidget(
                      symbolImage: data.symbol.image,
                      chainImage: data.symbol.chainImage,
                      name: data.symbol.symbol ?? '',
                      chainName: data.symbol.chain ?? '',
                    ),
                  ),
                  onTap: () {
                    MSXOnChainTracker.trackButtonClick(
                      'OnChain首页热门榜列表点击代币',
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
          );
        });
  }
}
