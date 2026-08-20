// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_finance/msx_finance_enum.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_currency_select_popup.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_left_right_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_order_list_modal.dart';
import 'package:msx/msx_common/msx_typedef.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:rational/rational.dart';

import 'package:msx/msx_widgets/msx_rounded_corners_label.dart';
import 'package:msx/generated/jc_assets.dart';

///  理财订单 tab view
class MSXFinanceOrderListChildView extends StatefulWidget {
  final MSXJCFinanceProductType productType;

  const MSXFinanceOrderListChildView({super.key, required this.productType});

  @override
  State<MSXFinanceOrderListChildView> createState() => MSX_FinanceOrderListChildViewState();
}

class MSX_FinanceOrderListChildViewState extends State<MSXFinanceOrderListChildView> {
  final RefreshController _refreshController = RefreshController(initialRefresh: false);
  final repository = MSXFinanceRepository();

  List<MSXOrderItem> _orderList = [];

  var _hasNextPage = true;
  var _currentPage = 1;

  List<MSXCurrencyConfig?>? _coinConfig = [];

  List<String> filterItemText = [];

  @override
  void initState() {
    super.initState();
    var last30 = getSubtractDay(30);
    _startTime = last30.first;
    _endTime = last30.second;

    _coinConfig = MSXCurrencyConfigRepository().getSpotCoinList(null);

    _onRefresh();
    if (widget.productType == MSXJCFinanceProductType.SHARK_FIN) {
      _orderList = [MSXOrderItem(), MSXOrderItem()];
    }
  }

  List<Widget> _orderToWidgets(MSXOrderItem item) {
    final orderStatus = MSXFinanceOrder.fromString(item.financeOrderType) ?? MSXFinanceOrder.SUBSCRIBE;

    final List<Widget> views = [];
    //状态移下来

    var textColor = context.cvColors().green;
    var status = MSXFinanceOrderStatus.fromString(item.financeOrderStatus) ?? MSXFinanceOrderStatus.PENDING;

    switch (status) {
      case MSXFinanceOrderStatus.PENDING:
        textColor = context.cvColors().main;
        break;
      case MSXFinanceOrderStatus.FAIL:
        textColor = context.cvColors().red;
        break;
      default:
    }

    views.add(MSXLeftRightText(
        leftText: context.l10n().status,
        leftStyle: context.size14Color646468(),
        rightStyle: TextStyle(fontSize: 14, color: textColor),
        rightText: status.getName(context)));
    views.add(const SizedBox(
      height: 8,
    ));

    views.add(MSXLeftRightText(
        leftText: context.l10n().type,
        leftStyle: context.size14Color646468(),
        rightStyle: context.size14Color1d1d1f(),
        rightText: orderStatus.getName(context)));
    views.add(const SizedBox(
      height: 8,
    ));

    if (widget.productType != MSXJCFinanceProductType.LAUNCH_POOL) {
      views.add(MSXLeftRightText(
        leftText: context.l10n().penalty_amount,
        leftStyle: context.size14Color646468(),
        rightStyle: context.size14Color1d1d1f(),
        rightText: item.penalty == null ? "0" : item.penalty.toString(),
      ));
      views.add(const SizedBox(
        height: 8,
      ));
    }

    if (widget.productType != MSXJCFinanceProductType.DEMAND_SAVING &&
        widget.productType != MSXJCFinanceProductType.LAUNCH_POOL) {
      num duration = item.duration ?? 0;
      String productDuration = context.l10n().home_day.format([(item.duration ?? 0).toString()]);
      if (duration <= 0) {
        productDuration = context.l10n().rate_persistent;
      }
      views.add(MSXLeftRightText(
        leftText: context.l10n().duration,
        leftStyle: context.size14Color646468(),
        rightStyle: context.size14Color1d1d1f(),
        rightText: productDuration,
      ));
      views.add(const SizedBox(
        height: 8,
      ));
    }
    if (widget.productType == MSXJCFinanceProductType.HASH_RATE ||
        widget.productType == MSXJCFinanceProductType.RATE_PERSISTENT ||
        widget.productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      if (orderStatus != MSXFinanceOrder.SETTLE_INTEREST) {
        Decimal amount = Decimal.parse(item.amount.toString());
        Decimal productPrice = Decimal.parse(item.productPrice.toString());
        Rational piece = amount / productPrice;
        String pieceString = piece.toString().toDecimalString() ?? "0";
        if (orderStatus == MSXFinanceOrder.REDEEM) {
          // 赎回直接取amount，不用除productPrice
          pieceString = item.amount ?? "--";
        }
        views.add(MSXLeftRightText(
            leftStyle: context.size14Color646468(),
            rightStyle: context.size14Color1d1d1f(),
            leftText: context.l10n().tranche_amount,
            rightText: "$pieceString ${context.l10n().piece}"));
        if ((item.stakingAmount ?? 0) > 0) {
          views.add(const SizedBox(
            height: 8,
          ));
          views.add(MSXLeftRightText(
              leftStyle: context.size14Color646468(),
              rightStyle: context.size14Color1d1d1f(),
              leftText: context.l10n().finance_staking_quantity,
              rightText: ((item.stakingAmount ?? 0) <= 0)
                  ? "--"
                  : "${item.stakingAmount?.toDecimalString() ?? "0"} ${item.stakingCurrency?.toUpperCase() ?? ""}"));
        }
      } else {
        views.add(MSXLeftRightText(
          leftStyle: context.size14Color646468(),
          rightStyle: context.size14Color1d1d1f(),
          leftText: context.l10n().amount,
          // 10LTC
          rightText: "${item.amount?.toDecimalString() ?? ""} ${item.interestCurrency?.toUpperCase()}",
          onTapValue: () {
            showBasicDialog(
                context: context,
                title: context.l10n().hint,
                content: context.l10n().hash_rate_amount_tips,
                positiveText: context.l10n().i_know);
          },
        ));
      }
      views.add(const SizedBox(
        height: 8,
      ));
    } else {
      var mCurrency = item.currency?.toUpperCase() ?? item.interestCurrency?.toUpperCase();
      if (widget.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
        if (orderStatus == MSXFinanceOrder.SETTLE_INTEREST || orderStatus == MSXFinanceOrder.REINVEST_INTEREST) {
          mCurrency = item.interestCurrency?.toUpperCase();
        } else {
          mCurrency = item.currency?.toUpperCase();
        }
      }
      views.add(MSXLeftRightText(
        leftStyle: context.size14Color646468(),
        rightStyle: context.size14Color1d1d1f(),
        leftText: context.l10n().amount,
        rightText: "${item.amount?.toDecimalString() ?? ""} $mCurrency",
      ));
      views.add(const SizedBox(
        height: 8,
      ));
    }
    // 鲨鱼鳍只有利息又最终年化
    if (widget.productType == MSXJCFinanceProductType.SHARK_FIN && orderStatus == MSXFinanceOrder.SETTLE_INTEREST) {
      List<MSXApy> apyList = item.apy?.where((e) => e != null).map((e) => e!).toList() ?? [];
      final apyText = MSXApy.apyListToStringShow(apyList);
      views.add(MSXLeftRightText(
        leftStyle: context.size14Color646468(),
        rightStyle: context.size14Color1d1d1f(),
        leftText: context.l10n().finance_finalApy,
        // rightText: "${item.finalApy?.decimal.scaleString(digits: 2)}%",
        rightText: apyText,
      ));
      views.add(const SizedBox(
        height: 8,
      ));
    }

    late String leftText = context.l10n().finance_create_time;
    if (widget.productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      leftText = context.l10n().initiation_time;
    }
    views.add(MSXLeftRightText(
        leftStyle: context.size14Color646468(),
        rightStyle: context.size14Color1d1d1f(),
        leftText: leftText,
        rightText: item.startTime != null ? formatTime(item.startTime?.toInt() ?? 0) : ""));
    views.add(const SizedBox(
      height: 8,
    ));

    if (widget.productType != MSXJCFinanceProductType.LAUNCH_POOL) {
      views.add(MSXLeftRightText(
          leftStyle: context.size14Color646468(),
          rightStyle: context.size14Color1d1d1f(),
          leftText: context.l10n().finance_got_time,
          rightText: item.arrivalTime != null ? formatTime(item.arrivalTime?.toInt() ?? 0) : ""));
      views.add(const SizedBox(
        height: 8,
      ));
    }

    return views;
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    String coinLogo = "";
    final item = _orderList[index];
    if (widget.productType == MSXJCFinanceProductType.HASH_RATE) {
      final currency = item.isMultiInterest == true ? item.mainCurrency : item.interestCurrency;
      final coin =
          _coinConfig?.firstOrNullWhere((element) => element?.currency?.toUpperCase() == currency?.toUpperCase());
      coinLogo = coin?.logo ?? '';
    } else if (widget.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      final coin = _coinConfig
          ?.firstOrNullWhere((element) => element?.currency?.toUpperCase() == item.interestCurrency?.toUpperCase());
      coinLogo = coin?.logo ?? '';
    } else {
      final coin =
          _coinConfig?.firstOrNullWhere((element) => element?.currency?.toUpperCase() == item.currency?.toUpperCase());
      coinLogo = coin?.logo ?? '';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          height: 14,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Row(children: [
                SizedBox(
                    width: 22,
                    height: 22,
                    child: MSXJCNetWorkImage(
                      coinLogo,
                    )),
                const SizedBox(
                  width: 6,
                ),
                Text(
                  widget.productType == MSXJCFinanceProductType.LAUNCH_POOL
                      ? "${item.interestCurrency?.toUpperCase()}-${item.currency?.toUpperCase()}${context.l10n().prize_pool}"
                      : item.productName?.toUpperCase() ?? "",
                  style: context.h2(),
                ),
                Expanded(
                  child: Container(),
                ),
                //状态 标签移到下面
                // Align(
                //   alignment: Alignment.centerRight,
                //   child: MSX_Status(
                //     needBgc: false,
                //       status: MSXFinanceOrderStatus.fromString(
                //               item.financeOrderStatus) ??
                //           MSXFinanceOrderStatus.PENDING),
                // ),
              ]),
              const SizedBox(
                height: 16,
              ),
              ..._orderToWidgets(item),
              const SizedBox(
                height: 14,
              ),
            ],
          ),
        ),
        Container(
          color: context.cvColors().divideFirstLine,
          height: 1,
        ),
      ],
    );
  }

  _onFilterRefresh() {
    _currentPage = 1;
    _onRefresh();
  }

  _onRefresh() {
    repository
        .getOrders(
      page: _currentPage,
      currencyId: _currentCurrencyID,
      productType: widget.productType.value,
      startTime: _startTime.millisecondsSinceEpoch,
      financeOrderType: _currentOrderType?.value,
      endTime: _endTime.millisecondsSinceEpoch,
    )
        .then((v) {
      _finishLoad();
      _hasNextPage = v?.hasNext ?? true;
      setState(() {
        if (_currentPage == 1) {
          _orderList = v?.items ?? [];
        } else {
          _orderList = _orderList.append(v?.items ?? []).toList();
        }
      });
      _currentPage++;
    }).onError((error, stackTrace) {
      _finishLoad();
    });
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (filterItemText.isEmpty) {
      filterItemText = [context.l10n().all_coin, context.l10n().all_type, context.l10n().last_month];
    }
    return Column(
      children: [
        MSXFilterView(
            itemsText: filterItemText,
            itemTaped: (index) {
              if (index == 0) {
                showCurrencySelectedBottomSheet();
              } else if (index == 1) {
                _showProductOrderSheet();
              } else if (index == 2) {
                showDateFilterSheet();
              }
            }),
        Expanded(
          child: SmartRefresher(
              enablePullUp: _hasNextPage,
              enablePullDown: true,
              onRefresh: () {
                _currentPage = 1;
                _onRefresh();
              },
              onLoading: () {
                _onRefresh();
              },
              controller: _refreshController,
              child: _orderList.isEmpty
                  ? MSXEmptyDataWidget(
                      prompt: context.l10n().no_data,
                      top: 220,
                      drawablePadding: 10,
                      icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _orderList.length,
                      itemBuilder: _itemBuilder)),
        )
      ],
    );
  }

  /// 当前选择的币种 id
  String? _currentCurrencyID;

  /// 当前选择的订单类型
  MSXFinanceOrder? _currentOrderType;
  int selectTypeIndex = 0;

  void _showProductOrderSheet() {
    List<MSXFinanceOrder> filterOrderItemTypes = [];
    switch (widget.productType) {
      case MSXJCFinanceProductType.NONE:
        filterOrderItemTypes = [];
        break;
      case MSXJCFinanceProductType.DEMAND_SAVING:
        filterOrderItemTypes = [MSXFinanceOrder.SUBSCRIBE, MSXFinanceOrder.REINVEST_INTEREST, MSXFinanceOrder.REDEEM];
        break;
      case MSXJCFinanceProductType.RUSH:
      case MSXJCFinanceProductType.TIME_SAVING:
        filterOrderItemTypes = [
          MSXFinanceOrder.SUBSCRIBE,
          MSXFinanceOrder.SETTLE_INTEREST,
          MSXFinanceOrder.REINVEST_INTEREST,
          MSXFinanceOrder.REDEEM
        ];
        break;
      case MSXJCFinanceProductType.HASH_RATE:
      case MSXJCFinanceProductType.RATE_PERSISTENT:
      case MSXJCFinanceProductType.RATE_CYCLICAL:
      case MSXJCFinanceProductType.LAUNCH_POOL:
        filterOrderItemTypes = [
          MSXFinanceOrder.SUBSCRIBE,
          MSXFinanceOrder.SETTLE_INTEREST,
          MSXFinanceOrder.REDEEM,
        ];
        break;
      case MSXJCFinanceProductType.POS_STAKING:
      case MSXJCFinanceProductType.SHARK_FIN:
        filterOrderItemTypes = [
          MSXFinanceOrder.SUBSCRIBE,
          MSXFinanceOrder.SETTLE_INTEREST,
          MSXFinanceOrder.REINVEST,
          MSXFinanceOrder.REDEEM,
        ];
        break;
    }
    final itemStrings = filterOrderItemTypes.map((e) => e.getName(context)).toList();
    itemStrings.insert(0, context.l10n().all_type);
    showActionChooseBottomSheet(
      context,
      title: context.l10n().type,
      actions: itemStrings,
      defaultSelectedItem: itemStrings[selectTypeIndex], //_currentOrderType!.getName(context)
      itemClicked: (index) {
        selectTypeIndex = index;
        setState(() {
          if (index == 0) {
            _currentOrderType = null;
            filterItemText[1] = context.l10n().all_type;
          } else {
            _currentOrderType = filterOrderItemTypes[index - 1];
            filterItemText[1] = _currentOrderType!.getName(context);
          }
          _onFilterRefresh();
        });
      },
    );
  }

  late DateTime _startTime, _endTime;

  void showDateFilterSheet() {
    final content = MSXDateTimeFilterView(
      defaultDateRange: Pair(_startTime, _endTime),
      onDatePicked: (t) {
        _startTime = t.startDate;
        _endTime = t.endDate;
        setState(() {
          var dateFilterText = "";
          if (t.isLast7) {
            dateFilterText = context.l10n().last_seven_day;
          } else if (t.isLast30) {
            dateFilterText = context.l10n().last_month;
          } else if (t.isLast90) {
            dateFilterText = context.l10n().last_three_month;
          } else {
            final dft = DateFormat("MM-dd");
            dateFilterText = "${dft.format(t.startDate)};${dft.format(t.endDate)}";
          }
          filterItemText[2] = dateFilterText;
        });
        context.pop();
        _onFilterRefresh();
      },
    );
    showJCModalBottomSheet(context, context.l10n().date_filter, content, 330);
  }

  void showCurrencySelectedBottomSheet() {
    var coins = _coinConfig
            ?.filter((element) => element?.id != null)
            .map((e) => Pair(e!.currency ?? "", e.id?.toString()))
            .toList() ??
        [];
    coins.insert(0, Pair(context.l10n().all_coin, null));
    final content = MSXCurrencyListViewWithSearchView(
      currencyList: coins,
      defaultSelectedCurrencyId: _currentCurrencyID,
      onItemTaped: (item) {
        _currentCurrencyID = item.second;
        setState(() {
          filterItemText[0] = item.second == null ? item.first : item.first.toUpperCase();
        });
        _onFilterRefresh();
        context.pop();
      },
    );
    showJCModalBottomSheet(context, "", content, MediaQuery.of(context).size.height / 3 * 2);
  }
}

@immutable
class MSX_Status extends StatefulWidget {
  final MSXFinanceOrderStatus status;
  final bool needBgc;

  const MSX_Status({Key? key, required this.status, this.needBgc = true}) : super(key: key);

  @override
  State<MSX_Status> createState() => MSX_StatusState();
}

class MSX_StatusState extends State<MSX_Status> {
  @override
  Widget build(BuildContext context) {
    var bgColor = context.cvColors().greenA10;
    var textColor = context.cvColors().green;
    switch (widget.status) {
      case MSXFinanceOrderStatus.PENDING:
        bgColor = context.cvColors().mainA10;
        textColor = context.cvColors().main;
        break;
      case MSXFinanceOrderStatus.FAIL:
        bgColor = context.cvColors().redA10;
        textColor = context.cvColors().red;
        break;
      default:
    }

    return MSXJCRoundedCornersLabelView(
      content: widget.status.getName(context),
      backgroundColor: widget.needBgc ? bgColor : Colors.white,
      textColor: textColor,
      leftRightPadding: 12,
      needBgc: widget.needBgc,
    );
  }
}

class MSXFilterItem extends StatelessWidget {
  final String text;

  const MSXFilterItem({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(
        text,
        style: context.font13(),
      ),
      const SizedBox(
        width: 4,
      ),
      SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
        width: 8,
        colorFilter: ColorFilter.mode(context.cvColors().textDisable, BlendMode.srcATop),
      ),
      const SizedBox(
        width: 24,
      )
    ]);
  }
}

class MSXFilterView extends StatefulWidget {
  final List<String> itemsText;
  final CallBackParam<int> itemTaped;

  const MSXFilterView({super.key, required this.itemsText, required this.itemTaped});

  @override
  State<MSXFilterView> createState() => MSX_FilterViewState();
}

class MSX_FilterViewState extends State<MSXFilterView> {
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        height: 1,
        color: context.cvColors().borderGutter,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: widget.itemsText
                .mapIndexed((index, e) => InkWell(
                    onTap: () {
                      widget.itemTaped(index);
                    },
                    child: MSXFilterItem(text: e)))
                .toList(),
          ),
        ),
      ),
    ]);
  }
}
