import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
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
  MSXMarketRankingListController logic = Get.find();

  final int _tabLength = 2;
  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;

  @override
  void initState() {
    _tabController = TabController(
        length: _tabLength,
        vsync: this,
        initialIndex: logic.subTabIndex >= _tabLength ? _tabLength - 1 : logic.subTabIndex);
    _tabController.addListener(() {
      logic.saveTabIndex(null, _tabController.index);
      // 子tab点击埋点
      _trackSubTabClick(_tabController.index);
      setState(() {});
    });
    super.initState();
  }

  @override
  void dispose() {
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
            // context.l10n().on_chain_title_simple
          ],
        ),
        MSXRankingListTitleView(),
        _buildContent(_tabController.index),
        Spacer(),
        MSXRankingListViewMore(
          objId: MSXHomeElementIds.exploreCoinListHot,
          objText: _getViewMoreTextByTabIndex(_tabController.index),
          onTap: () {
            if (_tabController.index == 0) {
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: 'all'),
                sticky: true,
              );
            } else if (_tabController.index == 1) {
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'futures', secondTab: 'U_BASED', thirdTab: 'all'),
                sticky: true,
              );
            } else {
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'onChain', secondTab: 'all'),
                sticky: true,
              );
            }
          },
        ),
      ],
    );
  }
  Widget _buildContent(int index) {
    if (index == 0) {
      return _buildSpotList();
    } else
      return _buildFutureList();
    // } else {
    //   return _buildOnChainList();
    // }
  }

  Widget _buildSpotList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          if (logic.hotSymbols?.isEmpty ?? true) {
            return MSXRankingListShimmer();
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
                  closePrice: e.price ,
                  convertPrice: convertPrice ?? '--',
                  quoteName: quoteConfig?.displayName ??
                      e.quoteCurrency?.toUpperCase() ??
                      '',
                  pricePrecision: e.pricePrecision,
                  logo: e.logo,
                  change: e.rate?.toDouble(),
                  objId: MSXHomeElementIds.exploreCoinListHot,
                  objText: 'Hot_Spot',
                  coinType: e.symbol ?? '',
                  onTap: () {
                    context.push(MSXRouterManifest.kLineMainPage(
                        type: MSXKlineMarketType.spot,
                        symbol: e.symbol ?? '', initPrice: e.price));
                  },
                );
              },
            ).toList(),
          );
        });
  }

  Widget _buildFutureList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          if (logic.hotContractSymbols?.isEmpty ?? true) {
            return MSXRankingListShimmer();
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
                      '${e.baseCurrency?.toUpperCase()}${e.quoteCurrency
                          ?.toUpperCase()} ?? ',
                  closePrice: e.price ?? '--',
                  convertPrice: convertPrice ?? '--',
                  logo: e.logo,
                  change: e.rate?.toDouble(),
                  isSpot: false,
                  pricePrecision: e.pricePrecision,
                  typeName: context
                      .l10n()
                      .futures_perpetual,
                  objId: MSXHomeElementIds.exploreCoinListHot,
                  objText: 'Hot_Futures',
                  coinType: e.symbol ?? '',
                  onTap: () {
                    context.push(MSXRouterManifest.kLineMainPage(
                        type: MSXKlineMarketType.uType,
                        symbol: e.symbol ?? '', initPrice: e.price));
                  },
                );
              },
            ).toList(),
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
                  closePrice: price ?? '--',
                  convertPrice: convertPrice ?? '--',
                  logo: data.symbol.image,
                  change: priceChange,
                  isOnChain: true,
                  nameSuffixWidget: MSXOnChainSymbolIconWidget(data: data.symbol),
                  objId: MSXHomeElementIds.exploreCoinListHot,
                  objText: 'Hot_OnChain',
                  coinType: data.symbol.symbol ?? '',
                  logoWidget: Container(
                    margin: EdgeInsets.only(right: 12),
                    child: MSXOnChainSymbolAvatarWidget(
                      symbolImage: data.symbol.image,
                      chainImage: data.symbol.chainImage,
                      name: data.symbol.symbol ?? '',
                      chainName: data.symbol.chain ?? '', ),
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
