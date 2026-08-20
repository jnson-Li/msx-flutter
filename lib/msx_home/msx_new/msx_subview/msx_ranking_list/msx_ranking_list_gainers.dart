import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';

import '../../../../main.dart';

class MSXRankingListGainers extends StatefulWidget {
  @override
  State<MSXRankingListGainers> createState() => MSX_RankingListGainersState();
}

class MSX_RankingListGainersState extends State<MSXRankingListGainers>
    with TickerProviderStateMixin {
  late TabController _tabController;
  MSXMarketRankingListController logic = Get.find();
  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.hideFutures == false;

  @override
  void initState() {
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: logic.subTabIndex);
    _tabController.addListener(() {
      logic.saveTabIndex(null, _tabController.index);
      setState(() {});
    });
    super.initState();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// 根据子tab索引获取ViewMore的obj_text
  String _getViewMoreTextByTabIndex(int index) {
    switch (index) {
      case 0:
        return 'ViewMore_Spot';
      case 1:
        return 'ViewMore_Futures';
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
          ],
        ),
        MSXRankingListTitleView(),
        _buildContent(_tabController.index),
        Spacer(),
        MSXRankingListViewMore(
          objId: MSXHomeElementIds.exploreCoinListGainer,
          objText: _getViewMoreTextByTabIndex(_tabController.index),
          onTap: () {
            if (_tabController.index == 0) {
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: 'all', thirdTab: 'all'),
                sticky: true,
              );
            } else{
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'futures', secondTab: 'U_BASED', thirdTab: 'all'),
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
    } else {
      return _buildFutureList();
    }
  }

  Widget _buildSpotList() {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          if (logic.increaseSymbols?.isEmpty ?? true) {
            return MSXRankingListShimmer();
          }
          return Column(
            children: logic.increaseSymbols!.map(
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
                  closePrice: e.price ?? '--',
                  convertPrice: convertPrice ?? '--',
                  quoteName: quoteConfig?.displayName ??
                      e.quoteCurrency?.toUpperCase() ??
                      '',
                  logo: e.logo,
                  pricePrecision: e.pricePrecision,
                  change: e.rate?.toDouble(),
                  onTap: () {
                    // 涨幅榜 Spot item 点击埋点
                    MSXHomeEventsTracker.trackExploreCoinListClick(
                      objId: MSXHomeElementIds.exploreCoinListGainer,
                      objText: 'Spot',
                      coinType: e.symbol ?? '',
                    );
                    context.push(MSXRouterManifest.kLineMainPage(
                        type: MSXKlineMarketType.spot,
                        symbol: e.symbol ?? '',
                        initPrice: e.price));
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
          if (logic.increaseContractSymbols?.isEmpty ?? true) {
            return MSXRankingListShimmer();
          }
          return Column(
            children: logic.increaseContractSymbols!.map(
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
                  logo: e.logo,
                  change: e.rate?.toDouble(),
                  isSpot: false,
                  pricePrecision: e.pricePrecision,
                  typeName: context.l10n().futures_perpetual,
                  onTap: () {
                    // 涨幅榜 Futures item 点击埋点
                    MSXHomeEventsTracker.trackExploreCoinListClick(
                      objId: MSXHomeElementIds.exploreCoinListGainer,
                      objText: 'Futures',
                      coinType: e.symbol ?? '',
                    );
                    context.push(MSXRouterManifest.kLineMainPage(
                        type: MSXKlineMarketType.uType,
                        symbol: e.symbol ?? '',
                        initPrice: e.price));
                  },
                );
              },
            ).toList(),
          );
        });
  }
}
