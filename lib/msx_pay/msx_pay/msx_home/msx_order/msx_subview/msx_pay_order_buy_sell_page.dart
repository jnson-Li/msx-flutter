import 'dart:convert';
import 'dart:io';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_pay/msx_pay/msx_constants/msx_pay_transaction_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_order_cell_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_transfer_record_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_constant/msx_pay_order_record_status.dart';

class MSXPayOrderBuySellPage extends StatefulWidget {
  const MSXPayOrderBuySellPage(this.type, {super.key});

  final String type;

  @override
  State<MSXPayOrderBuySellPage> createState() =>
      MSXJuPayOrderBuySellPageState();
}

class MSXJuPayOrderBuySellPageState extends State<MSXPayOrderBuySellPage> {
  /// about buy or sell order list param
  final List<MSXPayOrderModel> bsDataArray = [];
  late int bsCurrentPage = 1;
  bool bsIsWaitingLoad = true;
  late bool bsHasNextPage = true;
  late DateTime bsStartTime, bsEndTime;
  int? bsTxType;
  String? bsCurrentTypeDisplayName;
  String? bsCurrentStatusDisplayName;
  String? bsStatus; // 1-处理中 2-成功 3-失败
  final bsRefreshController = RefreshController(initialRefresh: false);

  ///network
  final networkRepository = MSXPayRepository();
  final _scrollController = ScrollController(keepScrollOffset: false);

  //输入框控制器
  List<String> filterItemText = [];
  int _transferTitle1LineStrLength = -1;
  late MSXPayHomeController payHomeController;

  @override
  void initState() {
    super.initState();
    var last30 = getSubtractDay(30);
    bsStartTime = last30.first;
    bsEndTime = last30.second;
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }
    bsRefreshData();
  }

  @override
  void dispose() {
    super.dispose();
    bsRefreshController.dispose();
  }

  //buy&&sell
  void bsRefreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      bsCurrentPage = 1;
      bsDataArray.clear();
      bsIsWaitingLoad = true;
    } else {
      bsCurrentPage++;
    }
    await fetchOrderRecord();
    _bsFinishLoad();
  }

//
  _bsFinishLoad() {
    if (bsRefreshController.isLoading) {
      bsRefreshController.loadComplete();
    }
    if (bsRefreshController.isRefresh) {
      bsRefreshController.refreshCompleted();
    }
    bsIsWaitingLoad = false;
  }

  Future fetchOrderRecord() async {
    List<MSXPayOrderModel>? result;
    try {
      result = await networkRepository.fetchOrderRecordList(
          status: bsStatus,
          page: bsCurrentPage,
          tradeType: widget.type,
          startTime: bsStartTime.millisecondsSinceEpoch,
          endTime: bsEndTime.millisecondsSinceEpoch,
          pageSize: 20);
    } catch (e) {}
    setState(() {
      if (result != null) {
        bsDataArray.addAll(result);
        bsHasNextPage = result.length >= 20;
      }
      bsIsWaitingLoad = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_transferTitle1LineStrLength < 0) {
      final double maxWidth = (MediaQuery.of(context).size.width - 50) * 0.5;
      _transferTitle1LineStrLength =
          MSXPayOrderCellWidget.estimateMaxCharsPerLine(
              style: context.font14().copyWith(
                    height: 1.42857,
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textFirst,
                  ),
              maxWidth: maxWidth);
    }

    _setupBuyAndSellData();
    return _getBuySellWidget();
  }

  void _setupBuyAndSellData() {
    if (filterItemText.isEmpty) {
      filterItemText = [
        context.l10n().all_coin,
        context.l10n().all_type,
        context.l10n().last_month
      ];
    }
  }

  Widget _getBuySellWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        topWidget(),
        Expanded(
            child: bsIsWaitingLoad
                ? _shimmerWidget()
                : bsDataArray.isEmpty
                    ? MSXEmptyDataWidget(
                        icon: context
                            .asset(MsximageAsset.assetSvgMsxIconsNoResult),
                      )
                    : Stack(
                        children: [
                          SmartRefresher(
                            enablePullUp: bsHasNextPage,
                            enablePullDown: true,
                            controller: bsRefreshController,
                            onRefresh: () => bsRefreshData(isRefresh: true),
                            onLoading: () {
                              return bsRefreshData(isRefresh: false);
                            },
                            child: ListView.builder(
                              controller: _scrollController,
                              itemCount: bsDataArray.length,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(
                                  bottom: 20, left: 16, right: 16, top: 0),
                              itemBuilder: _itemBuilder,
                            ),
                          ),
                          Positioned(
                            bottom: 40,
                            right: 20,
                            child: MSXJCBackToTopWidget(
                                controller: _scrollController),
                          ),
                        ],
                      )),
      ],
    );
  }

  void tapFilterStatus() {
    bsCurrentStatusDisplayName =
        bsCurrentStatusDisplayName ?? context.l10n().msx_pay_all_status;
    final titles;
    if (widget.type.toLowerCase() == 'buy') {
      titles = [
        context.l10n().msx_pay_all_status,
        context.l10n().msx_pay_order_status_pending,
        context.l10n().msx_pay_order_status_transfer,
        context.l10n().msx_pay_order_status_expire,
        context.l10n().msx_pay_order_status_completed,
        context.l10n().msx_pay_order_status_failed
      ];
    } else {
      titles = [
        context.l10n().msx_pay_all_status,
        context.l10n().msx_pay_order_status_pending,
        context.l10n().msx_pay_remittance_review,
        context.l10n().msx_pay_order_status_completed,
        context.l10n().msx_pay_order_status_failed
      ];
    }

    int selectedIndex = titles
        .lastIndexWhere((element) => element == bsCurrentStatusDisplayName);
    showItemChooseDialog(context,
            list: titles,
            selectedIndex: selectedIndex,
            maxShowCount: 5,
            isShowDividerLine: true)
        .then((value) {
      setState(() {
        final int index = value["index"];
        if (selectedIndex != index) {
          setState(() {
            ///入金
            if (widget.type.toLowerCase() == 'buy') {
              if (index == 0) {
                bsCurrentStatusDisplayName = context.l10n().msx_pay_all_status;
                bsStatus = null;
                // _positionMode = MSXPositionType.none;
              } else if (index == 1) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'PENDING';
              } else if (index == 2) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'TRANSFER';
              } else if (index == 3) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'EXPIRE';
              } else if (index == 4) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'COMPLETED';
              } else if (index == 5) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'FAILED';
              } else {
                // _positionMode = MSXPositionType.isolated;
              }
            }

            ///出局
            else {
              if (index == 0) {
                bsCurrentStatusDisplayName = context.l10n().msx_pay_all_status;
                bsStatus = null;
                // _positionMode = MSXPositionType.none;
              } else if (index == 1) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'TRANSFER';
              } else if (index == 2) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'REVIEW';
              } else if (index == 3) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'COMPLETED';
              } else if (index == 4) {
                bsCurrentStatusDisplayName = titles[index];
                bsStatus = 'FAILED';
              } else {
                // _positionMode = MSXPositionType.isolated;
              }
            }

            bsRefreshData(isRefresh: true);
          });
        }
      });
    });
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final orderModel = bsDataArray[index];

    return InkWell(
      onTap: () => {
        ///汇款
        if (orderModel.tradeType?.toLowerCase() == 'sell')
          {
            context.push(
                '${MSXPayRouterManifest.MSXPayRemittanceOrderDetail}?orderId=${orderModel.orderId}')
          }
        else

          ///入金else
          {_handleItemTap(orderModel)}
      },
      child: MSXPayOrderCellWidget(
        userID: payHomeController.userInfoModel?.userId ?? -1,
        orderModel: orderModel,
        transferTitle1LineStrLength: _transferTitle1LineStrLength,
        subTxType: widget.type.toLowerCase() == 'buy'
            ? 701
            : widget.type.toLowerCase() == 'sell'
                ? 801
                : null,
      ),
    );
  }

  void _handleItemTap(MSXPayOrderModel orderModel) {
    //韩国入金渠道
    if (orderModel.channel == MSXPayKrwRepository.CHANNEL_CODE) {
      //check order statue ,if it is pending then go to payment page
      if (orderModel.status == MSXPayOrderRecordStatus.pending) {
        context.push(
            '${MSXPayRouterManifest.MSXPayOrderlPage}?txId=${orderModel.txId}&channelCode=${MSXPayKrwRepository.CHANNEL_CODE}',
            extra: MSXPayOrderRecordInfoArgs(orderModel: orderModel));
      } else {
        context.push(MSXPayRouterManifest.MSXPayKrwOrderInfoPage,
            extra: MSXPayOrderRecordInfoArgs(orderModel: orderModel));
      }
    } else if (orderModel.channelCode == MSXPayKrwRepository.CHANNEL_CODE_CV) {
      if (orderModel.status == MSXPayOrderRecordStatus.pending) {
        context
            .push(
                '${MSXPayRouterManifest.MSXPayVndOrderPage}?channelCode=${orderModel.channelCode}',
                extra: json.encode(orderModel.toJson()))
            .then((value) {
          if (value == true) {
            context.popHybrid();
          }
        });
      } else {
        context
            .push(MSXPayRouterManifest.MSXPayOrderRecordInfoPage,
                extra: MSXPayOrderRecordInfoArgs(orderModel: orderModel))
            .then((value) {
          if (value == true) {
            context.popHybrid();
          }
        });
      }
    } else {
      context.push(MSXPayRouterManifest.MSXPayOrderRecordInfoPage,
          extra: MSXPayOrderRecordInfoArgs(orderModel: orderModel));
    }
  }

  void tapFilterType() {
    bsCurrentTypeDisplayName =
        bsCurrentTypeDisplayName ?? context.l10n().msx_pay_all_categories;
    final List<String> titles = [
      context.l10n().msx_pay_all_categories,
      context.l10n().msx_pay_pay,
      context.l10n().msx_pay_receipt,
      context.l10n().msx_pay_transfer
    ];
    int selectedIndex =
        titles.lastIndexWhere((element) => element == bsCurrentTypeDisplayName);
    showItemChooseDialog(context,
            list: titles,
            selectedIndex: selectedIndex,
            maxShowCount: 5,
            isShowDividerLine: true)
        .then((value) {
      setState(() {
        final int index = value["index"];
        if (selectedIndex != index) {
          setState(() {
            if (index == 0) {
              bsTxType = null;
              bsCurrentTypeDisplayName = context.l10n().msx_pay_all_categories;
            } else if (index == 1) {
              // _positionMode = MSXPositionType.none;
              bsTxType = MSXPayTransactionType.scanPayment.value;
              bsCurrentTypeDisplayName = context.l10n().msx_pay_pay;
            } else if (index == 2) {
              bsTxType = MSXPayTransactionType.scanReceive.value;
              bsCurrentTypeDisplayName = context.l10n().msx_pay_receipt;
              // _positionMode = MSXPositionType.crossed;
            } else if (index == 3) {
              bsTxType = MSXPayTransactionType.transfer.value;
              bsCurrentTypeDisplayName = context.l10n().msx_pay_transfer;
              // _positionMode = MSXPositionType.isolated;
            }
            bsRefreshData(isRefresh: true);
          });
        }
      });
    });
  }

  void showDateFilterSheet() {
    final content = MSXDateTimeFilterView(
      defaultDateRange: Pair(bsStartTime, bsEndTime),
      onDatePicked: (t) {
        bsStartTime = t.startDate;
        bsEndTime = t.endDate;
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
            dateFilterText =
                "${dft.format(t.startDate)};${dft.format(t.endDate)}";
          }
          filterItemText[2] = dateFilterText;
        });
        context.pop();
        bsRefreshData(isRefresh: true);
        // _onFilterRefresh();
      },
    );
    final totalHeight = Platform.isIOS ? 300.0 : 280.0;
    showJCModalBottomSheet(
        context, context.l10n().date_filter, content, totalHeight);
  }

  Widget topWidget() {
    return Container(
      margin: const EdgeInsets.only(left: 16.0, right: 16.0),
      height: 36,
      // color: Colors.red,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            InkWell(
              onTap: () {
                tapFilterStatus();
              },
              child: Row(
                children: [
                  Text(
                    bsCurrentStatusDisplayName ??
                        context.l10n().msx_pay_all_status,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxJupayCategoryDropdown,
                      ),
                      width: 12,
                      height: 12),
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showDateFilterSheet();
              },
              child: Row(
                children: [
                  Text(
                    filterItemText[2],
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textFirst),
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxJupayCategoryDropdown,
                      ),
                      width: 12,
                      height: 12)
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXPayTransactionShimmerWidget());
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: list.intoColumn()),
    );
  }
}
