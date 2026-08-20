import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_funds_history/msx_weight/msx_spot_funds_history_normal_view.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_list_child_view.dart';

/// 事件合约资金历史记录视图
class MSXEventFundsHistoryListView extends StatefulWidget {
  const MSXEventFundsHistoryListView({Key? key}) : super(key: key);

  @override
  State<MSXEventFundsHistoryListView> createState() => MSX_EventFundsHistoryListViewState();
}

class MSX_EventFundsHistoryListViewState extends State<MSXEventFundsHistoryListView> {
  late RefreshController refreshController;

  bool isLoading = true;
  List<MSXFundingHistoryPagingItem> listData = [];

  // 时间筛选
  int startTime = 0;
  int endTime = 0;
  late DateTime _startTimeDate;
  late DateTime _endTimeDate;
  String dateFilterText = "";

  // 分页
  String? fromId = "";

  @override
  void initState() {
    super.initState();
    var last30 = getSubtractDay(30);
    _startTimeDate = last30.first;
    _endTimeDate = last30.second;
    refreshController = RefreshController(initialRefresh: false);
    _getData();
  }

  void _getData({bool isRefresh = false}) {
    MSXSpotFundsHistoryRepository().getEventHistoryList("", fromId, startTime, endTime).then((value) {
      List<MSXFundingHistoryPagingItem> list = [];
      value?.items?.forEach((element) {
        final amount = element.amount?.toDecimalString() ?? "0";
        final numValue = element.amount ?? 0;
        final priceWithSign =
            numValue == 0 ? amount : "${element.side?.toUpperCase() == "SUB" ? "-" : "+"}$amount";

        var bean = MSXFundingHistoryPagingItem(
            id: element.id,
            currency: element.currency,
            price: priceWithSign,
            time: element.timestamp,
            bottomRightText: element.remark ?? context.l10n().jc_event,
            status: 0,
            side: element.side,
            remark: element.remark,
            timeMS: DateFormat('yyyy-MM-dd HH:mm:ss')
                .format(DateTime.fromMillisecondsSinceEpoch(element.timestamp ?? 0)),
            productType: element.from.toString(),
            type: MSXSpotFundsHistoryTag.Event.value);
        list.add(bean);
      });
      setState(() {
        isLoading = false;
        if (isRefresh) {
          listData = list;
        } else {
          listData.addAll(list);
        }
      });
      if (value?.hasNext == false) {
        refreshController.loadNoData();
      }
      if (isRefresh) {
        refreshController.refreshCompleted();
      } else {
        refreshController.refreshCompleted();
      }
    }).onError((error, stackTrace) {
      _doError();
    });
  }

  void _doError() {
    setState(() {
      isLoading = false;
    });
    refreshController.refreshFailed();
    refreshController.loadComplete();
    refreshController.refreshCompleted();
  }

  void _refreshData() {
    fromId = "";
    _getData(isRefresh: true);
  }

  /// 时间筛选弹框
  void _getTimeWidget() {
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
        _refreshData();
      },
    );
    showJCModalBottomSheet(context, context.l10n().date_filter, content, 330);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MSXCommonDividerLine(),
        // 筛选控件
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.commonPageMargin, 14, MSXUIConstants.commonPageMargin, 0),
          child: Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // 日期筛选
              InkWell(
                onTap: _getTimeWidget,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                  child: SvgPicture.asset(
                    // TODO 图片缺失
                    context.asset(context.asset(MsximageAsset.assetSvgMsxIconsArrowDown), noDark: true),
                    width: 16,
                    height: 16,
                    colorFilter:
                        ColorFilter.mode(context.cvColors().textSecond, BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SmartRefresher(
            enablePullUp: true,
            enablePullDown: true,
            onRefresh: _refreshData,
            onLoading: () {
              fromId = listData.isEmpty ? "" : listData[listData.length - 1].id;
              _getData();
            },
            controller: refreshController,
            child: isLoading
                ? const MSXHistoryShimmerWidget()
                : listData.isEmpty
                    ? MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoAssetsIcon))
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: listData.length,
                        itemBuilder: (context, index) {
                          final price = listData[index].price ?? "";
                          final amountColor = !price.startsWith("+") && !price.startsWith("-")
                              ? null
                              : price.startsWith("-")
                                  ? context.cvColors().negative
                                  : context.cvColors().positive;

                          return MSXSpotFundsHistoryNormalViewWidget(
                            coinName: listData[index].currency ?? "",
                            time: listData[index].timeMS ?? "",
                            amount: price,
                            subContent: listData[index].bottomRightText ?? "",
                            type: listData[index].type ?? "",
                            amountColor: amountColor,
                            itemTap: () {
                              // 事件合约暂无详情页
                            },
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}
