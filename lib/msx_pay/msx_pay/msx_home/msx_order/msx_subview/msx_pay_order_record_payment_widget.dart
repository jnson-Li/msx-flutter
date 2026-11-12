import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_info/msx_pay_payment_order_info_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_constants/msx_pay_transaction_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_pay_payment_order_cell_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_order_cell_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_pay_order_record_controller.dart';

class MSXPayOrderRecordPaymentWidget extends StatefulWidget {
  @override
  State<MSXPayOrderRecordPaymentWidget> createState() =>
      MSX_JuPayOrderRecordPaymentWidgetState();
}

class MSX_JuPayOrderRecordPaymentWidgetState
    extends State<MSXPayOrderRecordPaymentWidget> {
  final MSXPayOrderRecordController controller =
      Get.find<MSXPayOrderRecordController>();
  final MSXPayHomeController payHomeController =
      Get.find<MSXPayHomeController>();
  int _transferTitle1LineStrLength = -1;
  List<String> filterItemText = [];
  final _scrollController = ScrollController(keepScrollOffset: false);

  @override
  void initState() {
    super.initState();
  }

  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final orderModel = controller.paymentDataArray[index];

    return InkWell(
      onTap: () => context.push(MSXPayRouterManifest.MSXPayOrderPaymentInfoPage,
          extra: MSXPayPaymentOrderInfoArgs(orderModel: orderModel)),
      child: MSXPayPaymentOrderCellWidget(
        userID: payHomeController.userInfoModel?.userId ?? -1,
        orderModel: orderModel,
        transferTitle1LineStrLength: _transferTitle1LineStrLength,
      ),
    );
  }

  void tapFilterType() {
    controller.paymentCurrentTypeDisplayName =
        controller.paymentCurrentTypeDisplayName ??
            context.l10n().msx_pay_all_categories;
    final List<String> titles = [
      context.l10n().msx_pay_all_categories,
      context.l10n().msx_pay_pay,
      context.l10n().msx_pay_receipt,
    ];
    int selectedIndex = titles.lastIndexWhere(
        (element) => element == controller.paymentCurrentTypeDisplayName);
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
              controller.paymentTxType = null;
              controller.paymentCurrentTypeDisplayName =
                  context.l10n().msx_pay_all_categories;
            } else if (index == 1) {
              controller.paymentTxType = 1;
              // _positionMode = MSXPositionType.none;
              controller.paymentTxType =
                  MSXPayTransactionType.scanPayment.value;
              controller.paymentCurrentTypeDisplayName =
                  context.l10n().msx_pay_pay;
            } else if (index == 2) {
              controller.paymentTxType = 2;
              controller.paymentTxType =
                  MSXPayTransactionType.scanReceive.value;
              controller.paymentCurrentTypeDisplayName =
                  context.l10n().msx_pay_receipt;
              // _positionMode = MSXPositionType.crossed;
            } else if (index == 3) {
              controller.paymentTxType = MSXPayTransactionType.transfer.value;
              controller.paymentCurrentTypeDisplayName =
                  context.l10n().msx_pay_transfer;
              // _positionMode = MSXPositionType.isolated;
            }
            controller.paymentRefreshData(isRefresh: true);
          });
        }
      });
    });
  }

  void tapFilterStatus() {
    controller.paymentCurrentStatusDisplayName =
        controller.paymentCurrentStatusDisplayName ??
            context.l10n().msx_pay_all_status;
    final List<String> titles = [
      context.l10n().msx_pay_all_status,
      context.l10n().msx_pay_order_status_pending,
      context.l10n().msx_pay_success,
      context.l10n().msx_pay_order_status_transfer,
      context.l10n().msx_pay_order_status_failed
    ];
    int selectedIndex = titles.lastIndexWhere(
        (element) => element == controller.paymentCurrentStatusDisplayName);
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
              controller.paymentCurrentStatusDisplayName =
                  context.l10n().msx_pay_all_status;
              controller.paymentStatus = null;
              // _positionMode = MSXPositionType.none;
            } else if (index == 1) {
              controller.paymentCurrentStatusDisplayName = titles[index];
              controller.paymentStatus = 'PENDING';
            } else if (index == 2) {
              controller.paymentCurrentStatusDisplayName = titles[index];
              controller.paymentStatus = 'SUCCESS';
            } else if (index == 3) {
              controller.paymentCurrentStatusDisplayName = titles[index];
              controller.paymentStatus = 'PROCESSING';
            } else if (index == 4) {
              controller.paymentCurrentStatusDisplayName = titles[index];
              controller.paymentStatus = 'FAIL';
            } else {
              // _positionMode = MSXPositionType.isolated;
            }
            controller.paymentRefreshData(isRefresh: true);
          });
        }
      });
    });
  }

  void showDateFilterSheet() {
    final content = MSXDateTimeFilterView(
      defaultDateRange:
          Pair(controller.paymentStartTime, controller.paymentEndTime),
      onDatePicked: (t) {
        controller.paymentStartTime = t.startDate;
        controller.paymentEndTime = t.endDate;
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
        controller.paymentRefreshData(isRefresh: true);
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
                tapFilterType();
              },
              child: Row(
                children: [
                  Text(
                      controller.paymentCurrentTypeDisplayName ??
                          context.l10n().msx_pay_all_categories,
                      style: context
                          .font12()
                          .copyWith(color: context.cvColors().textFirst)),
                  const SizedBox(
                    width: 4,
                  ),
                  SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxPayCategoryDropdown,
                      ),
                      width: 12,
                      height: 12)
                ],
              ),
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                tapFilterStatus();
              },
              child: Row(
                children: [
                  Text(
                    controller.paymentCurrentStatusDisplayName ??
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
                        MsximageAsset.assetSvgMsxPayCategoryDropdown,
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
                        MsximageAsset.assetSvgMsxPayCategoryDropdown,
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

    if (filterItemText.isEmpty) {
      filterItemText = [
        context.l10n().all_coin,
        context.l10n().all_type,
        context.l10n().last_month
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        topWidget(),
        Expanded(
            child: Obx(
          () => controller.paymentIsWaitingLoad.value
              ? _shimmerWidget()
              : controller.paymentDataArray.isEmpty
                  ? MSXEmptyDataWidget(
                      icon:
                          context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
                    )
                  : Stack(
                      children: [
                        SmartRefresher(
                          enablePullUp: controller.paymentHasNextPage,
                          enablePullDown: true,
                          controller: controller.paymentRefreshController,
                          onRefresh: () =>
                              controller.paymentRefreshData(isRefresh: true),
                          onLoading: () {
                            return controller.paymentRefreshData(
                                isRefresh: false);
                          },
                          child: ListView.builder(
                            controller: _scrollController,
                            itemCount: controller.paymentDataArray.length,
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
                    ),
        )),
      ],
    );
  }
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

class MSXPayTransactionShimmerWidget extends StatelessWidget {
  const MSXPayTransactionShimmerWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: const SizedBox(
                    width: 130,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: const SizedBox(
                    width: 100,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15.2),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: const SizedBox(
                    width: 120,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: const SizedBox(
                    width: 50,
                    height: 15,
                  ).intoShimmer(context),
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          const MSXCommonDividerLine()
        ],
      ),
    );
  }
}
