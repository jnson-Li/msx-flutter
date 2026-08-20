import 'package:auto_size_text/auto_size_text.dart';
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
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_view_more.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_market_tab.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_countdown_timer_widget.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_new_widget.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

class MSXRankingListNew extends StatefulWidget {
  @override
  State<MSXRankingListNew> createState() => MSX_RankingListNewState();
}

class MSX_RankingListNewState extends State<MSXRankingListNew>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXMarketRankingListController>(
        id: MSXMarketRankingListController.rankingListDataUpdate,
        builder: (logic) {
          if (logic.newSymbols?.isEmpty ?? true) {
            return MSXRankingListShimmer();
          }
          List<MSXHomeListWidgetModel> listing = [];
          List<MSXHomeListWidgetModel> upcoming = [];
          List<MSXHomeListWidgetModel> newList = [];
          logic.newSymbols!.forEach((e) {
            if (e.isUpcoming == true) {
              upcoming.add(e);
            } else if (e.isListing == true) {
              listing.add(e);
            } else {
              newList.add(e);
            }
          });
          
          // 按 endtime 降序排序
          listing.sort((a, b) {
            final aEndTime = a.listingEndTime ?? 0;
            final bEndTime = b.listingEndTime ?? 0;
            return bEndTime.compareTo(aEndTime);
          });

          List<Widget> widgetList = [];
          if (listing.isNotEmpty) {
            widgetList.addAll(_buildListing(logic, listing));
          }
          if (upcoming.isNotEmpty) {
            widgetList.addAll(_buildUpcoming(logic, upcoming));
          }
          if (newList.isNotEmpty) {
            widgetList.add(MSXRankingListTitleView());
            widgetList.add(_buildSpotList(logic, newList));
          }
          widgetList.add(Spacer());
          widgetList.add(MSXRankingListViewMore(
            objId: MSXHomeElementIds.exploreCoinListNewListing,
            objText: 'ViewMore_Spot',
            onTap: () {
              eventBus.fire(
                MSXMarketTabSelectEvent(firstTab: 'spot', secondTab: 'all'),
                sticky: true,
              );
            },
          ));
          return Column(
            children: widgetList,
          );
        });
  }

  Widget _buildSpotList(MSXMarketRankingListController logic,
      List<MSXHomeListWidgetModel> newList) {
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
            symbolName:
                baseConfig?.displayName ?? e.baseCurrency?.toUpperCase() ?? '',
            closePrice: e.price ?? '--',
            convertPrice: convertPrice ?? '--',
            quoteName: quoteConfig?.displayName ??
                e.quoteCurrency?.toUpperCase() ??
                '',
            logo: e.logo,
            showLogo: true,
            pricePrecision: e.pricePrecision,
            change: e.rate?.toDouble(),
            onTap: () {
              // 新币榜 item 点击埋点
              MSXHomeEventsTracker.trackExploreCoinListClick(
                objId: MSXHomeElementIds.exploreCoinListNewListing,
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
  }

  List<Widget> _buildUpcoming(MSXMarketRankingListController logic, List<MSXHomeListWidgetModel> upcoming) {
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
              type: MSXKlineMarketType.spot,
              symbol: element.symbol ?? '',
            ));
          },
          child: Container(
            height: 60,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: 12),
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
                          placeholderWidget:
                          SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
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
                            Text(baseConfig?.displayName ??
                                element.baseCurrency?.toUpperCase() ??
                                '',
                              style: context.cvColors().textFirst.s16W500,),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text('/${quoteConfig?.displayName ?? element.quoteCurrency?.toUpperCase() ?? ''}',
                                style: context.cvColors().textThird.s12W400,),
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
                        logic.stopTopMarketFollow();
                        logic.startTopMarketFollow();
                      },
                    ),
                    SizedBox(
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

  List<Widget> _buildListing(MSXMarketRankingListController logic, List<MSXHomeListWidgetModel> listing) {
    List<Widget> listingWidgets = [
      ...listing.mapIndexed((index, element) {
        final baseConfig = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.baseCurrency ?? '');
        final quoteConfig = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.quoteCurrency ?? '');
        return InkWell(
          onTap: () {
            context.push(MSXRouterManifest.kLineMainPage(
              type: MSXKlineMarketType.spot,
              symbol: element.symbol ?? '',
            ));
          },
          child: Container(
            height: 60,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: 12),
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
                          placeholderWidget:
                          SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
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
                            Text(baseConfig?.displayName ??
                                element.baseCurrency?.toUpperCase() ??
                                '',
                              style: context.cvColors().textFirst.s16W500,),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text('/${quoteConfig?.displayName ?? element.quoteCurrency?.toUpperCase() ?? ''}',
                                style: context.cvColors().textThird.s12W400,),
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
                        logic.stopTopMarketFollow();
                        logic.startTopMarketFollow();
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
