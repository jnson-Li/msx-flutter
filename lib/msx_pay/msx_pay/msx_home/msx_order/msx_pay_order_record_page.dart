import 'dart:io';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_constant/msx_pay_order_record_status.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_pay_order_record_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_subview/msx_pay_order_buy_sell_page.dart';
import 'package:msx/msx_pay/msx_savo/msx_controller/msx_cexpay_savo_deposit_controller.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_pay/msx_pay/msx_constants/msx_pay_transaction_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_order_cell_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_subview/msx_pay_order_record_payment_widget.dart';

class MSXPayOrderRecordPage extends StatefulWidget {
  final String? backPath;
  final int? index;
  const MSXPayOrderRecordPage({Key? key, this.backPath, this.index})
      : super(key: key);

  @override
  State<MSXPayOrderRecordPage> createState() => MSX_JuPayOrderRecordPageState();
}

class MSX_JuPayOrderRecordPageState extends State<MSXPayOrderRecordPage>
    with SingleTickerProviderStateMixin {
  final networkRepository = MSXPayRepository();
  late MSXPayHomeController payHomeController;
  late MSXPayOrderRecordController controller;
  late TabController _tabController;

  final _scrollController = ScrollController(keepScrollOffset: false);

  bool isLoading = true;
  int? index = 0;

  //输入框控制器
  List<String> filterItemText = [];
  int _transferTitle1LineStrLength = -1;

  void dispose() {
    _scrollController.dispose();
    _tabController.dispose();
    Get.delete<MSXPayOrderRecordController>();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _setup();
    controller.paymentRefreshData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<MSXPaySavoDepositController>() == true) {
        Get.find<MSXPaySavoDepositController>().fiatController.text = "";
      }
    });
  }

  void _setup() {
    _tabController =
        TabController(initialIndex: widget.index ?? 0, length: 3, vsync: this);
    controller =
        Get.put<MSXPayOrderRecordController>(MSXPayOrderRecordController());
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        controller.currentOrderRecordType = _tabController.index == 0
            ? MSXOrderRecordType.payment
            : MSXOrderRecordType.buyAndSell;
      }
    });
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
    } else {
      context.push(MSXPayRouterManifest.MSXPayOrderRecordInfoPage,
          extra: MSXPayOrderRecordInfoArgs(orderModel: orderModel));
    }
  }

  void tapFilterType() {
    controller.bsCurrentTypeDisplayName = controller.bsCurrentTypeDisplayName ??
        context.l10n().msx_pay_all_categories;
    final List<String> titles = [
      context.l10n().msx_pay_all_categories,
      context.l10n().msx_pay_pay,
      context.l10n().msx_pay_receipt,
      context.l10n().msx_pay_transfer
    ];
    int selectedIndex = titles.lastIndexWhere(
        (element) => element == controller.bsCurrentTypeDisplayName);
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
              controller.bsTxType = null;
              controller.bsCurrentTypeDisplayName =
                  context.l10n().msx_pay_all_categories;
            } else if (index == 1) {
              // _positionMode = MSXPositionType.none;
              controller.bsTxType = MSXPayTransactionType.scanPayment.value;
              controller.bsCurrentTypeDisplayName = context.l10n().msx_pay_pay;
            } else if (index == 2) {
              controller.bsTxType = MSXPayTransactionType.scanReceive.value;
              controller.bsCurrentTypeDisplayName =
                  context.l10n().msx_pay_receipt;
              // _positionMode = MSXPositionType.crossed;
            } else if (index == 3) {
              controller.bsTxType = MSXPayTransactionType.transfer.value;
              controller.bsCurrentTypeDisplayName =
                  context.l10n().msx_pay_transfer;
              // _positionMode = MSXPositionType.isolated;
            }
            controller.bsRefreshData(isRefresh: true);
          });
        }
      });
    });
  }

  void tapFilterStatus() {
    controller.bsCurrentStatusDisplayName =
        controller.bsCurrentStatusDisplayName ??
            context.l10n().msx_pay_all_status;
    final List<String> titles = [
      context.l10n().msx_pay_all_status,
      context.l10n().msx_pay_order_status_pending,
      context.l10n().msx_pay_order_status_transfer,
      context.l10n().msx_pay_order_status_expire,
      context.l10n().msx_pay_order_status_completed,
      context.l10n().msx_pay_order_status_failed
    ];
    int selectedIndex = titles.lastIndexWhere(
        (element) => element == controller.bsCurrentStatusDisplayName);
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
              controller.bsCurrentStatusDisplayName =
                  context.l10n().msx_pay_all_status;
              controller.bsStatus = null;
              // _positionMode = MSXPositionType.none;
            } else if (index == 1) {
              controller.bsCurrentStatusDisplayName = titles[index];
              controller.bsStatus = 'PENDING';
            } else if (index == 2) {
              controller.bsCurrentStatusDisplayName = titles[index];
              controller.bsStatus = 'TRANSFER';
            } else if (index == 3) {
              controller.bsCurrentStatusDisplayName = titles[index];
              controller.bsStatus = 'EXPIRE';
            } else if (index == 4) {
              controller.bsCurrentStatusDisplayName = titles[index];
              controller.bsStatus = 'COMPLETED';
            } else if (index == 5) {
              controller.bsCurrentStatusDisplayName = titles[index];
              controller.bsStatus = 'FAILED';
            } else {
              // _positionMode = MSXPositionType.isolated;
            }
            controller.bsRefreshData(isRefresh: true);
          });
        }
      });
    });
  }

  void showDateFilterSheet() {
    final content = MSXDateTimeFilterView(
      defaultDateRange: Pair(controller.bsStartTime, controller.bsEndTime),
      onDatePicked: (t) {
        controller.bsStartTime = t.startDate;
        controller.bsEndTime = t.endDate;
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
        controller.bsRefreshData(isRefresh: true);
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
                    controller.bsCurrentStatusDisplayName ??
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

    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_order_record,
        onWillPop: () {
          if (widget.backPath == 'home') {
            context.popUntil(MSXPayRouterManifest.MSXPaySavoBuy);
            return false;
          }
          return true;
        },
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 44,
              margin: const EdgeInsets.only(left: 8),
              alignment: Alignment.centerLeft,
              child: TabBar(
                controller: _tabController,
                labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                // 控制间距
                isScrollable: true,
                labelColor: context.cvColors().textFirst,
                unselectedLabelColor: context.cvColors().textThird,
                labelStyle: context.cvColors().textFirst.s16W600,
                unselectedLabelStyle: context.cvColors().textThird.s16W600,
                indicator: const MSXJCCustomIndicator(),
                tabs: [
                  Tab(
                      text: context
                          .l10n()
                          .msx_pay_order_payment), //context.l10n().jupay_payment
                  Tab(text: context.l10n().msx_pay_order_buy),
                  Tab(
                      text: context
                          .l10n()
                          .msx_pay_order_sell), //context.l10n().jupay_buy_sell
                ],
              ),
            ),
            Container(
              color: context.cvColors().borderSubtle,
              width: double.infinity,
              height: 0.5,
            ),
            Expanded(
                child: TabBarView(controller: _tabController, children: [
              MSXPayOrderRecordPaymentWidget(),
              const MSXPayOrderBuySellPage('BUY'),
              const MSXPayOrderBuySellPage('SELL')
            ]))
          ],
        ),
      ),
    );
  }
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
