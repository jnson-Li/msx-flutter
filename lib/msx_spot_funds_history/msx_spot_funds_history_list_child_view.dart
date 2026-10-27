import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_side_and_time_sheet.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_spot_funds_history_normal_view.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_spot_funds_history_transfer_view.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_symbol_currency_choose_sheet.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/generated/jc_assets.dart';

import '../msx_common/msx_common_enum.dart';

class MSXSpotFundsHistoryListChildView extends StatefulWidget {
  const MSXSpotFundsHistoryListChildView({Key? key, required this.tag})
      : super(key: key);

  final MSXSpotFundsHistoryTag tag;

  @override
  State<MSXSpotFundsHistoryListChildView> createState() =>
      MSX_SpotFundsHistoryListChildViewState();
}

class MSX_SpotFundsHistoryListChildViewState
    extends State<MSXSpotFundsHistoryListChildView> {
  late RefreshController refreshController;

  bool isLoading = true;

  ///数据
  List<MSXFundingHistoryPagingItem> listData = <MSXFundingHistoryPagingItem>[];

  //市场/币种列表
  final List<Pair<String, String?>> _listSymbolCurrency = [];
  List<MSXCurrencyConfig>? spotConfig = [];

  //当前选择的市场/币种
  String _currentSymbolCurrency = "";
  String _currentSymbolCurrencyName = "";
  String _currentCurrencyID = "-1";

  //提现方向
  MSXFundsHistorySide orderSide = MSXFundsHistorySide.all;
  String? withOtherStr = "";

  //时间
  late DateTime _startTimeDate;
  late DateTime _endTimeDate;
  late int? startTime = 0;
  late int? endTime = 0;
  late String dateFilterText = context.l10n().copytrade_date_time;

  //状态
  late String status = "";
  late String statusName = context.l10n().status;
  late List<Pair<String, String>> statusList = [];

  //理财类型
  late String type = "";
  late String typeName = context.l10n().all_type;
  late List<String> typeList = [];

  //理财产品
  late String product = "";
  late String category = "";
  late String productName = context.l10n().finance_all_product;
  late List<String> productList = [];

  //借贷类型
  late String borrowingType = "";
  late String borrowingTypeName = context.l10n().all_type;
  late List<String> borrowingTypeList = [];

  //分页页数
  int page = 1;
  String? fromId = "";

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
    MSXCurrencyConfigRepository().asynGetAllCurrencyConfig().then((value) {
      spotConfig = value;
      if (widget.tag == MSXSpotFundsHistoryTag.Deposit ||
          widget.tag == MSXSpotFundsHistoryTag.Withdraw ||
          widget.tag == MSXSpotFundsHistoryTag.NFT ||
          widget.tag == MSXSpotFundsHistoryTag.Distribute ||
          widget.tag == MSXSpotFundsHistoryTag.Financial ||
          widget.tag == MSXSpotFundsHistoryTag.launchpad ||
          widget.tag == MSXSpotFundsHistoryTag.StakingLending) {
        if (spotConfig != null && spotConfig?.isNotEmpty == true) {
          _listSymbolCurrency.add(Pair(context.l10n().all_coin, "-1"));
          for (var element in spotConfig!) {
            _listSymbolCurrency
                .add(Pair(element.currency ?? "", element.id.toString()));
          }
        }
      }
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

  void _getData({bool isRefresh = false}) async {
    switch (widget.tag) {
      case MSXSpotFundsHistoryTag.Deposit:

        /// 请求充值数据
        MSXSpotFundsHistoryRepository()
            .getDepositHistoryList(
                page, _currentSymbolCurrency, status, startTime, endTime)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: element.currency,
                price: element.amount?.toDecimalString(),
                time: element.createdTimes,
                bottomRightText: getSpotDepositStatus(context, element.status),
                status: element.status,
                remark: "",
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        element.createdTimes ?? 0)),
                productType: element.type.toString(),
                type: MSXSpotFundsHistoryTag.Deposit.value);
            list.add(bean);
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
          if (value?.pageCount == page) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          if (listData.length == value?.totalCount) {
            refreshController.loadNoData();
          }
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.Withdraw:

        /// 请求提现数据
        MSXSpotFundsHistoryRepository()
            .getWithdrawHistoryList(
                page,
                _currentSymbolCurrency,
                status,
                orderSide == MSXFundsHistorySide.all
                    ? ""
                    : orderSide == MSXFundsHistorySide.sideOne
                        ? "0"
                        : "1",
                startTime,
                endTime)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: element.currency,
                price: element.amount?.toDecimalString(),
                time: element.createdTimes,
                bottomRightText: getSpotWithdrawStatus(context, element.status),
                status: element.status,
                remark: "",
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        element.createdTimes ?? 0)),
                productType: element.type.toString(),
                type: MSXSpotFundsHistoryTag.Withdraw.value);
            list.add(bean);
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
          if (value?.pageCount == page) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          if (listData.length == value?.totalCount) {
            refreshController.loadNoData();
          }
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.MSXTransfer:

        /// 请求划转数据
        MSXSpotFundsHistoryRepository()
            .getTransferHistoryList(fromId, startTime, endTime)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: element.currency,
                price: element.amount
                    ?.toDecimalString(isNeedGroupSeparator: true),
                time: element.createdTime,
                bottomRightText:
                    "${getTransferAccount(context, element.bizType)}>${getTransferAccount(context, element.toBizType)}",
                status: element.state,
                remark: "",
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        element.createdTime ?? 0)),
                productType: element.state.toString(),
                type: MSXSpotFundsHistoryTag.MSXTransfer.value);
            list.add(bean);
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
          if (value?.hasNext == false) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          refreshController.refreshCompleted(
              resetFooterState: value?.hasNext == false);
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.ExchangeXT:

        /// 请求兑$1JC$2
        MSXSpotFundsHistoryRepository()
            .getExchangeJCHistoryList(page, startTime, endTime)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: "${element.fromAmount} ${element.fromCoinName}",
                price: "${element.toAmount?.toDecimalString()} JC",
                time: element.createTimes,
                bottomRightText: "${context.l10n().fee}${element.toFee} JC",
                status: 0,
                remark: "",
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        element.createTimes ?? 0)),
                productType: element.toAmount.toString(),
                type: MSXSpotFundsHistoryTag.ExchangeXT.value);
            list.add(bean);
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
          if (value?.pageCount == page) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          refreshController.refreshCompleted(
              resetFooterState: value?.pageCount == page);
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.NFT:
        break;
      case MSXSpotFundsHistoryTag.Distribute:

        /// 请求分发数据
        MSXSpotFundsHistoryRepository()
            .getDistributeHistoryList(
                _currentSymbolCurrency, fromId, startTime, endTime)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: element.currency,
                price:
                    "${element.side?.toUpperCase() == "SUB" ? "-" : ""}${element.amount?.toDecimalString()}",
                time: element.timestamp,
                bottomRightText: element.remark,
                status: 0,
                side: element.side,
                remark: element.remark,
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        element.timestamp ?? 0)),
                productType: element.from.toString(),
                type: MSXSpotFundsHistoryTag.Distribute.value);
            list.add(bean);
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
          if (value?.hasNext == false) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.Financial:

        /// 请求理财数据
        MSXSpotFundsHistoryRepository()
            .getFinanceList(_currentSymbolCurrency.toLowerCase(), category,
                type, product, startTime, endTime, fromId)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: element.currency,
                price: element.amount?.toDecimalString(),
                time: element.time,
                bottomRightText:
                    "${getFinancialOrderType(context, element.financeOrderType)} - ${getFinancialProductType(context, element.productType)}",
                status: 0,
                remark: "",
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(element.time ?? 0)),
                productType: "",
                type: MSXSpotFundsHistoryTag.Financial.value);
            list.add(bean);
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
          if (value?.hasNext == false) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          refreshController.refreshCompleted(
              resetFooterState: value?.hasNext == false);
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.launchpad:
        MSXSpotFundsHistoryRepository()
            .getFinanceIeoList(
                currency: _currentSymbolCurrency.toLowerCase(),
                type: type,
                startTime: startTime,
                endTime: endTime,
                fromId: fromId)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id,
                currency: element.currency,
                price: element.amount?.toDecimalString(),
                time: element.time,
                bottomRightText:
                    MSXLaunchpadFundType.fromString(element.type)?.name(context),
                status: 0,
                timeMS: getDefaultFormat(newPattern: 'yyyy-MM-dd HH:mm:ss')
                    .format(
                        DateTime.fromMillisecondsSinceEpoch(element.time ?? 0)),
                productType: element.productType,
                type: MSXSpotFundsHistoryTag.launchpad.value);
            list.add(bean);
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
          if (value?.hasNext == false) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          refreshController.refreshCompleted(
              resetFooterState: value?.hasNext == false);
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.StakingLending:

        /// 请求借贷数据
        MSXSpotFundsHistoryRepository()
            .getLendList(_currentCurrencyID == "-1" ? "" : _currentCurrencyID,
                borrowingType, startTime, endTime, fromId == "-1" ? "" : fromId)
            .then((value) {
          List<MSXFundingHistoryPagingItem> list = [];
          value?.items?.forEach((element) {
            var bean = MSXFundingHistoryPagingItem(
                id: element.id.toString(),
                currency: element.currency,
                price: element.amount?.toDecimalString(),
                time: element.time,
                bottomRightText:
                    getLendProduceType(context, element.financeOrderType),
                status: 0,
                remark: "",
                timeMS: DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(element.time ?? 0)),
                productType: "",
                type: MSXSpotFundsHistoryTag.StakingLending.value);
            list.add(bean);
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
          if (value?.hasNext == false) {
            refreshController.loadNoData();
            refreshController.refreshCompleted();
          } else {
            refreshController.loadComplete();
            refreshController.refreshCompleted();
          }
          refreshController.refreshCompleted(
              resetFooterState: value?.hasNext == false);
        }).onError((error, stackTrace) {
          doError();
        });
        break;
      case MSXSpotFundsHistoryTag.OTCBuy:
        break;
      case MSXSpotFundsHistoryTag.Trade:
        break;
      case MSXSpotFundsHistoryTag.Event:
        break;
    }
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

  /// 提现其他筛选弹框
  void getOtherWidget() {
    var content = MSXSideAndTimeSheet(
      side: orderSide,
      defaultDateRange: Pair(_startTimeDate, _endTimeDate),
      sideTitleOne: context.l10n().wallet_on_chain_transfers,
      sideTitleTwo: context.l10n().wallet_id_internal_transfer,
      onDatePicked: (t) {
        _startTimeDate = t.startDate;
        _endTimeDate = t.endDate;
        setState(() {
          orderSide = t.side;
          startTime = _startTimeDate.millisecondsSinceEpoch;
          endTime = _endTimeDate.millisecondsSinceEpoch;
          var sideStr = orderSide == MSXFundsHistorySide.sideOne
              ? context.l10n().wallet_on_chain_transfers
              : orderSide == MSXFundsHistorySide.sideTwo
                  ? context.l10n().wallet_id_internal_transfer
                  : "";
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

  /// 理财状态筛选弹框
  void getStatusWidget() {
    if (statusList.isEmpty) {
      if (widget.tag == MSXSpotFundsHistoryTag.Deposit) {
        statusList.add(Pair("100", context.l10n().all));
        statusList.add(Pair("2", context.l10n().wallet_deposit_pending));
        statusList.add(Pair("3", context.l10n().wallet_deposit_succeed));
        statusList.add(Pair("4", context.l10n().wallet_deposit_failure));
      }
      if (widget.tag == MSXSpotFundsHistoryTag.Withdraw) {
        statusList.add(Pair("100", context.l10n().all));
        statusList.add(Pair("0", context.l10n().wallet_withdraw_status_review));
        statusList.add(Pair("6", context.l10n().withdraw_review));
        statusList.add(Pair("1", context.l10n().withdraw_coining));
        statusList.add(Pair("3", context.l10n().withdraw_success));
        statusList.add(Pair("4", context.l10n().wallet_deposit_failure));
        statusList.add(Pair("5", context.l10n().wallet_deposit_cancel));
      }
    }
    List<String> strList = [];
    for (var element in statusList) {
      strList.add(element.second);
    }
    final selectedLabel = statusName == context.l10n().all_type ||
            statusName == context.l10n().status ||
            statusName.isNullOrBlank
        ? context.l10n().all
        : statusName;
    // 类型筛选展示层：拖拽条、左对齐标题、无分割线选项。筛选状态仍由点击后的原分支写入。
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.radius12),
        ),
      ),
      builder: (sheetContext) {
        final colors = sheetContext.cvColors();
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: MSXUIConstants.spacing12,
                width: double.infinity,
                child: Center(
                  child: Container(
                    width: MSXUIConstants.px_31,
                    height: MSXUIConstants.px_3,
                    decoration: BoxDecoration(
                      color: colors.borderDefault,
                      borderRadius:
                          BorderRadius.circular(MSXUIConstants.radius999),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MSXUIConstants.spacing16,
                  MSXUIConstants.spacing12,
                  MSXUIConstants.spacing16,
                  MSXUIConstants.spacing8,
                ),
                child: Text(
                  sheetContext.l10n().type,
                  style: colors.textFirst.s18W500,
                ),
              ),
              for (var i = 0; i < strList.length; i++)
                InkWell(
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    setState(() {
                      if (i == 0) {
                        status = "";
                        statusName = context.l10n().all_type;
                      } else {
                        statusName = statusList[i].second;
                        if (statusName == context.l10n().withdraw_coining) {
                          status = "1,2";
                        } else {
                          status = statusList[i].first;
                        }
                      }
                      refreshData();
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.spacing16,
                      vertical: MSXUIConstants.spacing16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            strList[i],
                            style: sheetContext.font16(),
                          ),
                        ),
                        if (strList[i] == selectedLabel)
                          SvgPicture.asset(
                            sheetContext.asset(
                              MsximageAsset
                                  .assetSvgMsxIconsCommonCheckedIconV2,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 理财产品类型筛选弹框
  void getTypeWidget() {
    if (widget.tag == MSXSpotFundsHistoryTag.Financial) {
      typeList = [
        context.l10n().all_type,
        context.l10n().finance_subscribe,
        context.l10n().finance_redeem,
        context.l10n().finance_settle_interest,
      ];
    } else if (widget.tag == MSXSpotFundsHistoryTag.launchpad) {
      typeList = MSXLaunchpadFundType.values.map((e) => e.name(context)).toList();
      typeList.insert(0, context.l10n().all_type);
    }
    // 点选后写入类型筛选值。理财和 Launchpad 共用这段，展示层分开。
    void applyTypeSelection(int index) {
      setState(() {
        if (index == 0) {
          type = "";
          typeName = context.l10n().all_type;
        } else {
          typeName = typeList[index];
          if (widget.tag == MSXSpotFundsHistoryTag.Financial) {
            if (typeName == context.l10n().finance_subscribe) {
              type = FINANCE_SUBSCRIBE;
            } else if (typeName == context.l10n().finance_redeem) {
              type = FINANCE_REDEEM;
            } else if (typeName == context.l10n().finance_settle_interest) {
              type = FINANCE_INTEREST;
            }
          } else if (widget.tag == MSXSpotFundsHistoryTag.launchpad) {
            final t = MSXLaunchpadFundType.values[index - 1];
            type = t.value;
          }
        }
        refreshData();
      });
    }

    if (widget.tag != MSXSpotFundsHistoryTag.launchpad) {
      showActionChooseBottomSheet(
        context,
        title: context.l10n().type,
        actions: typeList,
        defaultSelectedItem:
            typeName.isNullOrBlank ? context.l10n().all_type : typeName,
        itemClicked: applyTypeSelection,
      );
      return;
    }

    final selectedLabel =
        typeName.isNullOrBlank ? context.l10n().all_type : typeName;
    // Launchpad 类型展示层：对齐提现状态弹层，不改选项和筛选结果。
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.radius12),
        ),
      ),
      builder: (sheetContext) {
        final colors = sheetContext.cvColors();
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: MSXUIConstants.spacing12,
                width: double.infinity,
                child: Center(
                  child: Container(
                    width: MSXUIConstants.px_31,
                    height: MSXUIConstants.px_3,
                    decoration: BoxDecoration(
                      color: colors.borderDefault,
                      borderRadius:
                          BorderRadius.circular(MSXUIConstants.radius999),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MSXUIConstants.spacing16,
                  MSXUIConstants.spacing12,
                  MSXUIConstants.spacing16,
                  MSXUIConstants.spacing8,
                ),
                child: Text(
                  sheetContext.l10n().type,
                  style: colors.textFirst.s18W500,
                ),
              ),
              for (var i = 0; i < typeList.length; i++)
                InkWell(
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    applyTypeSelection(i);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MSXUIConstants.spacing16,
                      vertical: MSXUIConstants.spacing16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            typeList[i],
                            style: sheetContext.font16(),
                          ),
                        ),
                        if (typeList[i] == selectedLabel)
                          SvgPicture.asset(
                            sheetContext.asset(
                              MsximageAsset
                                  .assetSvgMsxIconsCommonCheckedIconV2,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 借贷产品类型筛选弹框
  void getBorrowingTypeWidget() {
    if (borrowingTypeList.isEmpty) {
      borrowingTypeList.add(context.l10n().all_type);
      borrowingTypeList.add(context.l10n().staking_deductions);
      borrowingTypeList.add(context.l10n().stake_refund);
      borrowingTypeList.add(context.l10n().lending_and_lending);
      borrowingTypeList.add(context.l10n().loan_repayment);
      borrowingTypeList.add(context.l10n().forced_liquidation_return);
    }
    showActionChooseBottomSheet(
      context,
      title: context.l10n().type,
      actions: borrowingTypeList,
      defaultSelectedItem: borrowingTypeName.isNullOrBlank
          ? context.l10n().all_type
          : borrowingTypeName,
      itemClicked: (index) {
        setState(() {
          if (index == 0) {
            borrowingType = "";
            borrowingTypeName = context.l10n().all_type;
          } else {
            borrowingTypeName = borrowingTypeList[index];
            //需要根据接口定义设置borrowingType值
            if (borrowingTypeName == context.l10n().staking_deductions) {
              borrowingType =
                  MSXStakingLendingTypeTag.FINANCE_PLEDGE_DEDUCTION.value;
            } else if (borrowingTypeName == context.l10n().stake_refund) {
              borrowingType = MSXStakingLendingTypeTag.FINANCE_PLEDGE_RETURN.value;
            } else if (borrowingTypeName ==
                context.l10n().lending_and_lending) {
              borrowingType = MSXStakingLendingTypeTag.FINANCE_LOAN_LENDING.value;
            } else if (borrowingTypeName == context.l10n().loan_repayment) {
              borrowingType =
                  MSXStakingLendingTypeTag.FINANCE_LOAN_REPAYMENT.value;
            } else {
              borrowingType =
                  MSXStakingLendingTypeTag.FINANCE_FORCE_LIQUIDATE_RETURN.value;
            }
          }
          refreshData();
        });
      },
    );
  }

  /// 理财产品筛选弹框
  void getProductWidget() {
    if (productList.isEmpty) {
      productList.add(context.l10n().finance_all_product);
      // productList.add(context.l10n().finance_huo_qi);
      // productList.add(context.l10n().finance_hash_rate);
      productList.add(context.l10n().finance_launch_pool);
      // productList.add(context.l10n().finance_pos);
      // productList.add(context.l10n().finance_rush);
      productList.add(context.l10n().finance_ding_qi);
      // productList.add(context.l10n().finance_sharkfin);
    }
    showActionChooseBottomSheet(
      context,
      title: context.l10n().type,
      actions: productList,
      defaultSelectedItem: productName.isNullOrBlank ||
              productName == context.l10n().finance_all_product
          ? context.l10n().all
          : productName,
      itemClicked: (index) {
        setState(() {
          if (index == 0) {
            product = "";
            productName = context.l10n().finance_all_product;
          } else {
            productName = productList[index];
            if (productName == context.l10n().finance_huo_qi) {
              product = DEMAND_SAVING;
              category = "";
            } else if (productName == context.l10n().finance_hash_rate) {
              product = "";
              category = HASH_RATE;
            } else if (productName == context.l10n().finance_launch_pool) {
              product = LAUNCH_POOL;
              category = "";
            } else if (productName == context.l10n().finance_pos) {
              product = POS_STAKING;
              category = "";
            } else if (productName == context.l10n().finance_rush) {
              product = RUSH;
              category = "";
            } else if (productName == context.l10n().finance_ding_qi) {
              product = TIME_SAVING;
              category = "";
            } else if (productName == context.l10n().finance_sharkfin) {
              product = SHARK_FIN;
              category = "";
            }
          }
          refreshData();
        });
      },
    );
  }

  /// 刷新数据
  void refreshData() {
    page = 1;
    fromId = "";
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
                .copyWith(color: context.cvColors().textFirst),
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
    return Column(
      children: [
        const MSXCommonDividerLine(),
        _buildFilterPart(),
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
                    : listData[listData.length - 1].id;
                _getData();
              },
              controller: refreshController,
              child: isLoading
                  ? const MSXHistoryShimmerWidget()
                  : listData.isEmpty
                      ?  MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoDataNew),)
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: listData.length,
                          itemBuilder: (context, index) {
                            final item = listData[index];
                            if (widget.tag ==
                                MSXSpotFundsHistoryTag.MSXTransfer) {
                              return MSXSpotFundsHistoryTransferViewWidget(
                                coinName: item.currency ?? "",
                                time: item.timeMS ?? "",
                                amount: item.price ?? "",
                                direction: item.bottomRightText ?? "",
                              );
                            }
                            return MSXSpotFundsHistoryNormalViewWidget(
                              coinName: item.currency ?? "",
                              time: item.timeMS ?? "",
                              amount: item.price ?? "",
                              subContent: item.bottomRightText ?? "",
                              type: item.type ?? "",
                              itemTap: () {
                                if (widget.tag == MSXSpotFundsHistoryTag.Deposit) {
                                  openDepositDetail(
                                      context, item.id);
                                } else if (widget.tag ==
                                    MSXSpotFundsHistoryTag.Withdraw) {
                                  context.push(
                                      MSXWalletMainRouters.spotBillDetailPage(
                                          '2', item.id ?? "",
                                          fromHistory: true));
                                  // openWithdrawDetail(item.id ?? "",
                                  //     fromHistory: true);
                                } else if (widget.tag ==
                                    MSXSpotFundsHistoryTag.Distribute) {
                                  openDistributeDetail(
                                      context,
                                      item.price,
                                      item.currency,
                                      item.side,
                                      item.time,
                                      item.remark);
                                } else if (widget.tag ==
                                    MSXSpotFundsHistoryTag.NFT) {
                                  openNFTDetail(
                                      context,
                                      item.price,
                                      item.currency,
                                      item.side,
                                      item.time,
                                      item.remark);
                                }
                              },
                            );
                          },
                        )),
        ),
      ],
    );
  }

  _buildFilterPart(){
    //筛选控件
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(MSXUIConstants.commonPageMargin, 14,
          MSXUIConstants.commonPageMargin, 0),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              //币种或者市场
              if (widget.tag == MSXSpotFundsHistoryTag.Deposit ||
                  widget.tag == MSXSpotFundsHistoryTag.Withdraw ||
                  widget.tag == MSXSpotFundsHistoryTag.NFT ||
                  widget.tag == MSXSpotFundsHistoryTag.Trade ||
                  widget.tag == MSXSpotFundsHistoryTag.Distribute ||
                  widget.tag == MSXSpotFundsHistoryTag.Financial ||
                  widget.tag == MSXSpotFundsHistoryTag.launchpad ||
                  widget.tag == MSXSpotFundsHistoryTag.StakingLending)
                _dropdownButton(
                    title: _currentSymbolCurrencyName.isNullOrEmpty
                        ? context.l10n().all_coin
                        : _currentSymbolCurrencyName,
                    onTap: () {
                      getCurrencySelectedBottomSheet(
                        widget.tag == MSXSpotFundsHistoryTag.Trade ? 2 : 1,
                      );
                    }),
              //状态
              if (widget.tag == MSXSpotFundsHistoryTag.Deposit ||
                  widget.tag == MSXSpotFundsHistoryTag.Withdraw)
                _dropdownButton(
                    title: statusName,
                    onTap: () {
                      getStatusWidget();
                    }),
              //全部类型
              if (widget.tag == MSXSpotFundsHistoryTag.Financial ||
                  widget.tag == MSXSpotFundsHistoryTag.launchpad ||
                  widget.tag == MSXSpotFundsHistoryTag.StakingLending)
                _dropdownButton(
                    title: widget.tag == MSXSpotFundsHistoryTag.StakingLending
                        ? borrowingTypeName
                        : typeName,
                    onTap: () {
                      if (widget.tag == MSXSpotFundsHistoryTag.Financial ||
                          widget.tag == MSXSpotFundsHistoryTag.launchpad) {
                        getTypeWidget();
                      } else {
                        getBorrowingTypeWidget();
                      }
                    }),
              //全部产品
              if (widget.tag == MSXSpotFundsHistoryTag.Financial)
                _dropdownButton(
                    title: productName,
                    onTap: () {
                      getProductWidget();
                    }),
              if (widget.tag == MSXSpotFundsHistoryTag.MSXTransfer ||
                  widget.tag == MSXSpotFundsHistoryTag.ExchangeXT)
                _dropdownButton(
                    title: dateFilterText,
                    onTap: () {
                      getTimeWidget();
                    }),
            ],
          ),
          //日期
          if (widget.tag == MSXSpotFundsHistoryTag.Deposit ||
              widget.tag == MSXSpotFundsHistoryTag.MSXTransfer ||
              widget.tag == MSXSpotFundsHistoryTag.ExchangeXT ||
              widget.tag == MSXSpotFundsHistoryTag.NFT ||
              widget.tag == MSXSpotFundsHistoryTag.Distribute ||
              widget.tag == MSXSpotFundsHistoryTag.Financial ||
              widget.tag == MSXSpotFundsHistoryTag.Withdraw ||
              widget.tag == MSXSpotFundsHistoryTag.launchpad ||
              widget.tag == MSXSpotFundsHistoryTag.StakingLending)
            InkWell(
              onTap: () {
                if (widget.tag == MSXSpotFundsHistoryTag.Withdraw) {
                  getOtherWidget();
                } else {
                  getTimeWidget();
                }
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcIn,
                  ),
                  child: context.walletFilterImage(),
                ),
              ),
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
