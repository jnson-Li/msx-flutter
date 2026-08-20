import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_fund_history_item.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_asset_bill_model.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_symbol_currency_choose_sheet.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXWalletFundsHistoryMain extends StatefulWidget {
  const MSXWalletFundsHistoryMain({Key? key}) : super(key: key);

  @override
  State<MSXWalletFundsHistoryMain> createState() =>
      MSXWalletFundsHistoryMainState();
}

class MSXWalletFundsHistoryMainState
    extends State<MSXWalletFundsHistoryMain> {
  late RefreshController refreshController;

  bool isLoading = true;

  ///数据
  List<MSXWalletAssetBillModel> listData = <MSXWalletAssetBillModel>[];

  //当前选择的市场/币种
  String _currentSymbolCurrencyName = "";
  String _currentSymbolCurrency = "";
  String _currentCurrencyID = "-1";

  final List<Pair<String, String?>> _listSymbolCurrency = [];
  String? withOtherStr = "";

  //时间
  late DateTime _endTimeDate;
  late DateTime _startTimeDate;
  late int? endTime = 0;
  late int? startTime = 0;
  late String dateFilterText = context.l10n().copytrade_date_time;

  //状态
  late String statusName = context.l10n().type;
  late int status = 0;
  late List<Pair<String, String>> statusList = [];

  //分页页数
  int page = 1;

  @override
  void initState() {
    super.initState();
    var last30 = getSubtractDay(30);
    _startTimeDate = last30.first;
    _endTimeDate = last30.second;
    refreshController = RefreshController(initialRefresh: false);
    _getSymbolCurrencyList();
    _getData();
  }

  void _getSymbolCurrencyList() {
    // 获取币种列表
    MSXWalletRepository().getChainSymbol().then((value) {
      _listSymbolCurrency.add(Pair(context.l10n().all_coin, "-1"));
      for (var element in value!) {
        _listSymbolCurrency
            .add(Pair(element.symbol ?? "", element.symbolAddress.toString()));
      }
    });
  }

  void _getData({bool isRefresh = false}) async {
    MSXWalletRepository()
        .getOnChainAssetBillList(
            pageNum: page,
            startTime: startTime.toString(),
            endTime: endTime.toString(),
            opCode: status,
            symbol: _currentSymbolCurrency)
        .then((value) {
      List<MSXWalletAssetBillModel> list = [];
      value?.forEach((element) {
        list.add(element);
      });
      isLoading = false;
      if (isRefresh == true) {
        setState(() {
          listData = list;
        });
      } else {
        setState(() {
          listData.addAll(list);
        });
      }
      if (value!.length < 20) {
        refreshController.loadNoData();
        refreshController.refreshCompleted();
      } else {
        refreshController.loadComplete();
        refreshController.refreshCompleted();
      }
      refreshController.refreshCompleted(resetFooterState: value.length < 20);
    }).onError((error, stackTrace) {
      doError();
    });
  }

  void doError() {
    setState(() {
      isLoading = false;
    });
    refreshController.refreshFailed();
    refreshController.loadComplete();
    refreshController.refreshCompleted();
  }

  /// 时间筛选弹框
  void getTimeWidget() {
    var content = MSXDateTimeFilterView(
      defaultDateRange: Pair(_startTimeDate, _endTimeDate),
      onDatePicked: (t) {
        _startTimeDate = t.startDate;
        _endTimeDate = t.endDate;
        setState(() {
          startTime = _startTimeDate.millisecondsSinceEpoch;
          endTime = _endTimeDate.millisecondsSinceEpoch;
          if (t.isLast7) {
            dateFilterText = context.l10n().last_seven_day;
          } else if (t.isLast30) {
            dateFilterText = context.l10n().last_month;
          } else if (t.isLast90) {
            dateFilterText = context.l10n().last_three_month;
          } else {
            final dft = DateFormat("yyyy-MM-dd");
            dateFilterText =
                "${dft.format(t.startDate)} ${context.l10n().wallet_transfer_to} ${dft.format(t.endDate)}";
          }
        });
        context.pop();
        refreshData();
      },
    );
    showJCModalBottomSheet(context, context.l10n().date_filter, content, 330);
  }

  ///     String typeName = '';
  //     if (billModel.opCode == 1) {
  //       typeName = '划转';
  //     } else if (billModel.opCode == 2) {
  //       typeName = '交易';
  //     } else if (billModel.opCode == 3) {
  //       typeName = '划转费用';
  //     } else if (billModel.opCode == 4) {
  //       typeName = '交易费用';
  //     }
  void getStatusWidget() {
    if (statusList.isEmpty) {
      statusList.add(Pair("100", context.l10n().all));
      statusList.add(Pair("1", context.l10n().transfer));
      statusList.add(Pair("2", context.l10n().home_trade));
      // statusList.add(Pair("3", "划转费用"));
      statusList
          .add(Pair("4", context.l10n().on_chain_trade_order_trading_fee));
    }
    List<String> strList = [];
    for (var element in statusList) {
      strList.add(element.second);
    }
    showActionChooseBottomSheet(
      context,
      title: context.l10n().type,
      actions: strList,
      defaultSelectedItem: statusName == context.l10n().all_type ||
              statusName == context.l10n().status ||
              statusName.isNullOrBlank
          ? context.l10n().all
          : statusName,
      itemClicked: (index) {
        setState(() {
          if (index == 0) {
            status = 0;
            statusName = context.l10n().all_type;
          } else {
            statusName = statusList[index].second;
            if (statusName == context.l10n().on_chain_trade_order_trading_fee) {
              status = 4;
            } else {
              status = index;
            }
          }
          refreshData();
        });
      },
    );
  }

  /// 币种或者市场筛选弹框
  void getCurrencySelectedBottomSheet(int type) {
    final content = MSXSymbolCurrencyChooseSheet(
      currencyList: _listSymbolCurrency,
      defaultSelectedCurrencyId: _currentCurrencyID,
      type: type,
      onItemTaped: (item) {
        _currentCurrencyID = item.second ?? "";
        setState(() {
          _currentSymbolCurrencyName = item.first.toUpperCase();
          if (item.first == context.l10n().all_coin) {
            _currentSymbolCurrency = "";
          } else {
            _currentSymbolCurrency =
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

  /// 刷新数据
  void refreshData() {
    page = 1;
    _getData(isRefresh: true);
  }

  Widget _dropdownButton({
    required String title,
    required GestureTapCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Text(
            title,
            style: context
                .font12()
                .copyWith(color: context.cvColors().textSecond),
          ),
          const SizedBox(
            width: 4,
          ),
          context.walletDropDownImage(),
          const SizedBox(
            width: 20,
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: MSXJCAppBar(
        title: context.l10n().wallet_title_funding_history,
      ),
      body: Column(
        children: [
          const MSXCommonDividerLine(),
          //筛选控件
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(MSXUIConstants.commonPageMargin, 14,
                MSXUIConstants.commonPageMargin, 0),
            child: Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _dropdownButton(
                        title: _currentSymbolCurrencyName.isNullOrEmpty
                            ? context.l10n().all_coin
                            : _currentSymbolCurrencyName,
                        onTap: () {
                          getCurrencySelectedBottomSheet(2);
                        }),
                    _dropdownButton(
                        title: statusName,
                        onTap: () {
                          getStatusWidget();
                        }),
                  ],
                ),
                //日期
                InkWell(
                  onTap: () {
                    getTimeWidget();
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                    child: context.walletFilterImage()
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SmartRefresher(
                enablePullUp: true,
                enablePullDown: true,
                onRefresh: () {
                  refreshData();
                },
                onLoading: () {
                  page += 1;
                  _getData();
                },
                controller: refreshController,
                child: isLoading
                    ? const MSXHistoryShimmerWidget()
                    : listData.isEmpty
                        ?  MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),)
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: listData.length,
                            itemBuilder: (context, index) {
                              return MSXWalletFundHistoryItem(
                                  billModel: listData[index]);
                            },
                          )),
          ),
        ],
      ),
    );
  }
}

class MSXHistoryShimmerWidget extends StatelessWidget {
  const MSXHistoryShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(
                width: 70,
                height: 21,
              ).intoShimmer(context),
              const SizedBox(
                width: 90,
                height: 21,
              ).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(
                width: 100,
                height: 15,
              ).intoShimmer(context),
              const SizedBox(
                width: 60,
                height: 15,
              ).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            height: 1,
            decoration: BoxDecoration(
              color: context.cvColors().bgInputBoxBg,
            ),
          ),
        ],
      ),
    );
  }
}
