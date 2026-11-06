import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_side_and_time_sheet.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_symbol_currency_choose_sheet.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/generated/jc_assets.dart';

import '../msx_common/msx_common_enum.dart';

class MSXSpotFundsHistoryListTradeView extends StatefulWidget {
  const MSXSpotFundsHistoryListTradeView(
      {Key? key, this.product = MSXSpotProduct.spot})
      : super(key: key);

  /// 从 RWA 现货资产进入时为 rwa，成交列表和交易对筛选都只取 RWA 现货。
  final MSXSpotProduct product;

  @override
  State<MSXSpotFundsHistoryListTradeView> createState() =>
      MSX_SpotFundsHistoryListTradeViewState();
}

class MSX_SpotFundsHistoryListTradeViewState
    extends State<MSXSpotFundsHistoryListTradeView> {
  late RefreshController refreshController;

  bool isLoading = true;
  int page = 1;

  //市场列表
  List<Pair<String, String?>> listSymbol = [];

  //当前选择的市场/币种
  String? currentSymbol = "";
  String _currentSymbolID = "-1";
  int? startTime;
  int? endTime;
  String? fromId = "";
  String? dateFilterText = "";
  MSXFundsHistorySide orderSide = MSXFundsHistorySide.all;

  //日期
  late DateTime _startDateTime;
  late DateTime _endDateTime;

  //借款列表数据
  late List<MSXSpotFundsHistoryTradeItemResp?> listData = [];

  @override
  void initState() {
    super.initState();
    var last30 = getSubtractDay(30);
    _startDateTime = last30.first;
    _endDateTime = last30.second;
    refreshController = RefreshController(initialRefresh: false);
    //获取市场列表
    _getSymbolList();
    _getData(isRefresh: true);
  }

  void _getSymbolList() {
    MSXSpotMarketConfigRepository.forProduct(widget.product)
        .getSpotMarketConfigFromApi()
        .then((value) {
      if (!mounted) return;
      listSymbol.add(Pair(context.l10n().spot_all_symbol, "-1"));
      for (var element in value) {
        listSymbol.add(Pair(element.symbol ?? "", element.id.toString()));
      }
    });
  }

  void showCurrencySelectedBottomSheet(int type) {
    final content = MSXSymbolCurrencyChooseSheet(
      currencyList: listSymbol,
      defaultSelectedCurrencyId: _currentSymbolID,
      type: type,
      onItemTaped: (item) {
        _currentSymbolID = item.second ?? "";
        setState(() {
          if (item.first == context.l10n().spot_all_symbol) {
            currentSymbol = "";
          } else {
            currentSymbol =
                item.second == null ? item.first : item.first.toUpperCase();
          }
        });
        refreshData();
        context.pop();
      },
    );
    showJCModalBottomSheet(
        context, "", content, MediaQuery.of(context).size.height / 5 * 4);
  }

  void _getData({bool isRefresh = false}) async {
    MSXSpotFundsHistoryRepository()
        .getSpotFundsTradeList(
      currentSymbol,
      fromId,
      startTime,
      endTime,
      orderSide == MSXFundsHistorySide.all
          ? ""
          : orderSide == MSXFundsHistorySide.sideOne
              ? "BUY"
              : "SELL",
      product: widget.product,
    )
        .then((value) {
      isLoading = false;
      if ((value == null ||
              value.items == null ||
              value.items?.isEmpty == true) &&
          page == 1) {
        setState(() {
          listData = [];
          refreshController.loadNoData();
          refreshController.refreshCompleted();
        });
      } else {
        if (isRefresh == true) {
          if (value?.items != null) {
            listData.clear();
            setState(() {
              listData.addAll(
                  value?.items as Iterable<MSXSpotFundsHistoryTradeItemResp?>);
            });
          }
        } else {
          if (value?.items != null) {
            setState(() {
              listData.addAll(
                  value?.items as Iterable<MSXSpotFundsHistoryTradeItemResp?>);
            });
          }
        }
        if (listData.isEmpty == true) {
          refreshController.loadNoData();
          refreshController.refreshCompleted();
        } else {
          refreshController.loadComplete();
          refreshController.refreshCompleted();
        }
        if (value?.hasNext == false) {
          refreshController.loadNoData();
        }
      }
    }).onError((error, stackTrace) {
      setState(() {
        isLoading = false;
      });
      refreshController.refreshFailed();
      refreshController.loadComplete();
      refreshController.refreshCompleted();
    });
  }

  void getOtherWidget() {
    var content = MSXSideAndTimeSheet(
      side: orderSide,
      defaultDateRange: Pair(_startDateTime, _endDateTime),
      sideTitleOne: context.l10n().flutter_buy,
      sideTitleTwo: context.l10n().flutter_sell,
      onDatePicked: (t) {
        _startDateTime = t.startDate;
        _endDateTime = t.endDate;
        setState(() {
          orderSide = t.side;
          var sideStr = orderSide == MSXFundsHistorySide.sideOne
              ? context.l10n().flutter_buy
              : orderSide == MSXFundsHistorySide.sideTwo
                  ? context.l10n().flutter_sell
                  : "";
          startTime = _startDateTime.millisecondsSinceEpoch;
          endTime = _endDateTime.millisecondsSinceEpoch;
          if (t.isLast7) {
            dateFilterText = "$sideStr ${context.l10n().last_seven_day}";
          } else if (t.isLast30) {
            dateFilterText = "$sideStr ${context.l10n().last_month}";
          } else if (t.isLast90) {
            dateFilterText = "$sideStr ${context.l10n().last_three_month}";
          } else {
            final dft = DateFormat("MM-dd");
            dateFilterText =
                "$sideStr  ${dft.format(t.startDate)};${dft.format(t.endDate)}";
          }
        });
        context.pop();
        refreshData();
      },
    );
    showJCModalBottomSheet(
        context, context.l10n().wallet_other_filter, content, 450);
  }

  void refreshData() {
    page = 1;
    fromId = "";
    _getData(isRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MSXCommonDividerLine(),
        //筛选控件
        Padding(
            padding: const EdgeInsets.fromLTRB(MSXUIConstants.commonPageMargin, 14,
                MSXUIConstants.commonPageMargin, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () {
                    showCurrencySelectedBottomSheet(2);
                  },
                  child: Row(
                    children: [
                      Text(
                        currentSymbol.isNullOrBlank
                            ? context.l10n().spot_all_symbol
                            : currentSymbol
                                    ?.toUpperCase()
                                    .replaceAll("_", "/") ??
                                "",
                        style: context.font12().copyWith(
                            color: context.cvColors().textSecond),
                      ),
                      const SizedBox(
                        width: 4,
                      ),
                      context.walletDropDownImage()
                    ],
                  ),
                ),
                InkWell(
                  onTap: () {
                    getOtherWidget();
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                    child: context.walletFilterImage()
                  ),
                ),
              ],
            )),
        // Container(
        //   height: 1,
        //   decoration: BoxDecoration(
        //     color: context.cvColors().bgInputBoxBg,
        //   ),
        // ),

        Expanded(
          child: SmartRefresher(
              enablePullUp: true,
              enablePullDown: true,
              onRefresh: () {
                refreshData();
              },
              onLoading: () {
                page += 1;
                fromId = listData.isEmpty == true
                    ? ""
                    : listData[listData.length - 1]?.tradeId;
                _getData();
              },
              controller: refreshController,
              child: isLoading
                  ? const MSXShimmerWidget()
                  : listData.isEmpty == true
                      ?  MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),)
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: listData.length,
                          itemBuilder: (context, index) {
                            return MSXSpotFundsHistoryTradeItemWidget(
                                bean: listData[index]);
                          },
                        )),
        ),
      ],
    );
  }
}

class MSXShimmerWidget extends StatelessWidget {
  const MSXShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(
                    width: 68,
                    height: 21,
                  ).intoShimmer(context),
                  const SizedBox(
                    width: 105,
                    height: 21,
                  ).intoShimmer(context),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(
                    width: 12,
                    height: 17,
                  ).intoShimmer(context),
                ],
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
        Container(
          height: 1,
          decoration: BoxDecoration(
            color: context.cvColors().bgInputBoxBg,
          ),
        ),
      ],
    );
  }
}

class MSXSpotFundsHistoryTradeItemWidget extends StatelessWidget {
  const MSXSpotFundsHistoryTradeItemWidget({super.key, required this.bean});

  final MSXSpotFundsHistoryTradeItemResp? bean;

  @override
  Widget build(BuildContext context) {
    var itemSymbol = bean?.symbol ?? '';

    return Container(
      // padding: const EdgeInsets.all(16),
      padding: const EdgeInsets.fromLTRB(
          MSXUIConstants.px_20, MSXUIConstants.px_14, MSXUIConstants.px_20, 14),
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().bgDisable, width: 0.5))),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: Row(
                children: [
                  Text(
                    bean?.orderSide == "BUY"
                        ? context.l10n().flutter_buy
                        : context.l10n().flutter_sell,
                    style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: bean?.orderSide == "BUY"
                            ? context.cvColors().positive
                            : context.cvColors().negative),
                  ),
                  const SizedBox(
                    width: 6,
                  ),
                  Text(itemSymbol.toUpperCase().replaceAll("_", "/"),
                      style: context
                          .font16()
                          .copyWith( fontWeight: FontWeight.w500)),
                ],
              )),
              Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(bean?.time ?? 0)),
                style: context.font12().copyWith(
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textSecond),
              ),
            ],
          ),
          const SizedBox(
            height: 12,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().price_with_unit.format([bean?.quoteCurrency?.toUpperCase() ?? ""]),
                style: context.font14().copyWith(color: context.cvColors().textInverseTertiary),
              ),
              Text(
                bean?.price?.toDecimalString() ?? '',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context
                    .l10n()
                    .spot_quantity_with_currency
                    .format([bean?.baseCurrency?.toUpperCase() ?? '']),
                style: context.font14().copyWith(color: context.cvColors().textInverseTertiary),
              ),
              Text(
                bean?.quantity?.toDecimalString() ?? '',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${context.l10n().fee}(${bean?.feeCurrency?.toUpperCase()})',
                style: context.font14().copyWith(color: context.cvColors().textInverseTertiary),
              ),
              Text(
                bean?.fee ?? '',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${context.l10n().total}(${bean?.quoteCurrency?.toUpperCase()})',
                style: context.font14().copyWith(color: context.cvColors().textInverseTertiary),
              ),
              Text(
                bean?.quoteQty?.toDecimalString() ?? '',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () {
                  showBasicDialog(
                      context: context,
                      customContent: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).pop();
                              },
                              child: Image.asset(
                                  width: 20,
                                  height: 20,
                                  context.asset(
                                      MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                            ),
                          ),
                          const SizedBox(
                            height: 15,
                          ),
                          Text(
                            context.l10n().fee_dialog_title_1,
                            style: context
                                .h3()
                                .copyWith(fontWeight: MSXFontWeightXT.medium),
                          ),
                          const SizedBox(
                            height: 15,
                          ),
                          Text(
                            context.l10n().fee_dialog_content_1,
                            style: context.h5(),
                          ),
                          const SizedBox(
                            height: 15,
                          ),
                          Text(context.l10n().fee_dialog_title_2,
                              style: context
                                  .h3()
                                  .copyWith(fontWeight: MSXFontWeightXT.medium)),
                          const SizedBox(
                            height: 15,
                          ),
                          Text(context.l10n().fee_dialog_content_2,
                              style: context.h5()),
                        ],
                      ));
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n().spot_role,
                      style: context.font14().copyWith(color: context.cvColors().textInverseTertiary),
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                    Image.asset(
                      MsximageAsset.assetWebpMsxIconsNoticeIv,
                      width: 12,
                      height: 12,
                    ),
                  ],
                ),
              ),
              Text(
                bean?.takerMaker == MSXTakerMaker.taker ? 'Taker' : 'Maker',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
            ],
          )
        ],
      ),
    );
  }
}
