import 'dart:async';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_constants/msx_pay_sub_tx_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_pay_transaction_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';

class MSXPayTransferRecordPage extends StatefulWidget {
  const MSXPayTransferRecordPage({Key? key}) : super(key: key);

  @override
  State<MSXPayTransferRecordPage> createState() =>
      MSX_JuPayTransferRecordPageState();
}

class MSX_JuPayTransferRecordPageState extends State<MSXPayTransferRecordPage> {
  final networkRepository = MSXPayRepository();
  late MSXPayHomeController payHomeController;

  final _refreshController = RefreshController(initialRefresh: false);
  final _controller = ScrollController(keepScrollOffset: false);

  // 数据源数组
  final List<MSXPayTransactionModel> _dataArray = [];
  late int _currentPage = 1;

  // 等待加载数据
  late bool _isWaitingLoad = true;
  late bool _hasNextPage = true;
  late DateTime _startTime, _endTime;
  String? _currentTypeDisplayName;
  String? _currentStatusDisplayName;

  List<int>? _subTxTypes; // 新接口赛选
  int? _status; // 1-处理中 2-成功 3-失败
  bool isLoading = true;

  //输入框控制器
  List<String> filterItemText = [];
  int _transferTitle1LineStrLength = -1;

  @override
  void initState() {
    super.initState();
    _setup();
    var last30 = getSubtractDay(30);
    _startTime = last30.first;
    _endTime = last30.second;
    _refreshData();
  }

  void _setup() {
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }
  }

  Future fetchTransferRecord() async {
    final result = await networkRepository.fetchAccountFundHistory(
        subTxTypes: _subTxTypes,
        status: _status,
        page: _currentPage,
        startTime: _startTime.millisecondsSinceEpoch,
        endTime: _endTime.millisecondsSinceEpoch,
        pageSize: 20);
    _dataArray.addAll(result);
    _hasNextPage = result.length >= 20;
    setState(() {
      _isWaitingLoad = false;
    });
  }

  void _refreshData({bool isRefresh = true}) async {
    if (isRefresh) {
      _currentPage = 1;
      _dataArray.clear();
      setState(() {
        _isWaitingLoad = true;
      });
    } else {
      _currentPage++;
    }
    await fetchTransferRecord();
    _finishLoad();
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
    setState(() {
      _isWaitingLoad = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (filterItemText.isEmpty) {
      filterItemText = [
        context.l10n().all_coin,
        context.l10n().all_type,
        context.l10n().last_month
      ];
    }
    Widget? _itemBuilder(BuildContext context, int index) {
      final tx = _dataArray[index];

      return InkWell(
        onTap: () {
          _handlerSingleTransferRecordTap(tx);
        },
        child: MSXPayTransactionWidget(
          userID: payHomeController.userInfoModel?.userId ?? -1,
          transactionModel: tx,
        ),
      );
    }

    void tapFilterType() {
      _currentTypeDisplayName =
          _currentTypeDisplayName ?? context.l10n().msx_pay_all_categories;
      final List<String> titles = [
        context.l10n().msx_pay_all_categories,
        context.l10n().msx_pay_pay,
        context.l10n().msx_pay_receipt,
        context.l10n().msx_pay_transfer,
        context.l10n().msx_pay_fiat_deposit,
        context.l10n().msx_pay_order_sell,
        context.l10n().msx_pay_refund,
      ];
      int selectedIndex = titles
          .lastIndexWhere((element) => element == _currentTypeDisplayName);
      showItemChooseDialog(context,
              list: titles,
              selectedIndex: selectedIndex,
              maxShowCount: 6,
              isShowDividerLine: true)
          .then((value) {
        setState(() {
          final int index = value["index"];
          if (selectedIndex != index) {
            setState(() {
              if (index == 0) {
                _subTxTypes = null;
                _currentTypeDisplayName = context.l10n().msx_pay_all_categories;
              } else if (index == 1) {
                // _positionMode = MSXPositionType.none;
                _subTxTypes = [
                  MSXPaySubTxType.scanPay,
                  MSXPaySubTxType.qrPayPay
                ];
                _currentTypeDisplayName = context.l10n().msx_pay_pay;
              } else if (index == 2) {
                _subTxTypes = [
                  MSXPaySubTxType.scanReceive,
                  MSXPaySubTxType.qrPayReceive
                ];
                _currentTypeDisplayName = context.l10n().msx_pay_receipt;
                // _positionMode = MSXPositionType.crossed;
              } else if (index == 3) {
                _subTxTypes = [
                  MSXPaySubTxType.transferPay,
                  MSXPaySubTxType.transferReceive
                ];
                _currentTypeDisplayName = context.l10n().msx_pay_transfer;
                // _positionMode = MSXPositionType.isolated;
              } else if (index == 4) {
                _subTxTypes = [
                  MSXPaySubTxType.depositPay,
                  MSXPaySubTxType.depositReceive
                ];
                _currentTypeDisplayName = context.l10n().msx_pay_fiat_deposit;
                // _positionMode = MSXPositionType.isolated;
              } else if (index == 5) {
                _subTxTypes = [
                  MSXPaySubTxType.withdrawPay,
                  MSXPaySubTxType.withdrawReceive
                ];
                _currentTypeDisplayName = context.l10n().msx_pay_order_sell;
              } else if (index == 6) {
                _subTxTypes = [
                  MSXPaySubTxType.refundPay,
                  MSXPaySubTxType.refundReceive
                ];
                _currentTypeDisplayName = context.l10n().msx_pay_refund;
                // _positionMode = MSXPositionType.isolated;
              }
              _refreshData(isRefresh: true);
            });
          }
        });
      });
    }

    void tapFilterStatus() {
      _currentStatusDisplayName =
          _currentStatusDisplayName ?? context.l10n().msx_pay_all_status;
      final List<String> titles = [
        context.l10n().msx_pay_all_status,
        context.l10n().msx_pay_success,
        context.l10n().msx_pay_processing,
        context.l10n().msx_pay_fail
      ];
      int selectedIndex = titles
          .lastIndexWhere((element) => element == _currentStatusDisplayName);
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
                _currentStatusDisplayName = context.l10n().msx_pay_all_status;
                _status = null;
                // _positionMode = MSXPositionType.none;
              } else if (index == 1) {
                _currentStatusDisplayName = context.l10n().msx_pay_success;
                _status = 2;
              } else if (index == 2) {
                _currentStatusDisplayName = context.l10n().msx_pay_processing;
                _status = 1;
              } else if (index == 3) {
                _currentStatusDisplayName = context.l10n().msx_pay_fail;
                _status = 3;
              } else {
                // _positionMode = MSXPositionType.isolated;
              }
              _refreshData(isRefresh: true);
            });
          }
        });
      });
    }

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
              dateFilterText =
                  "${dft.format(t.startDate)};${dft.format(t.endDate)}";
            }
            filterItemText[2] = dateFilterText;
          });
          context.pop();
          _refreshData(isRefresh: true);
          // _onFilterRefresh();
        },
      );
      showJCModalBottomSheet(context, context.l10n().date_filter, content,
          280 + MediaQuery.of(context).padding.bottom);
    }

    Widget topWidget() {
      return Padding(
        padding: const EdgeInsets.only(
            left: 20.0, right: 20.0, top: 8, bottom: 12.0),
        child: Column(
          children: [
            SingleChildScrollView(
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
                            _currentTypeDisplayName ??
                                context.l10n().msx_pay_all_categories,
                            style: context.font12().copyWith(
                                color: context.cvColors().textSecond)),
                        const SizedBox(
                          width: 4,
                        ),
                        context.walletDropDownImage()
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
                          _currentStatusDisplayName ??
                              context.l10n().msx_pay_all_status,
                          style: context
                              .font12()
                              .copyWith(color: context.cvColors().textSecond),
                        ),
                        const SizedBox(
                          width: 4,
                        ),
                        context.walletDropDownImage()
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
                              .copyWith(color: context.cvColors().textSecond),
                        ),
                        const SizedBox(
                          width: 4,
                        ),
                        context.walletDropDownImage()
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_transaction_record,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          topWidget(),
          Expanded(
            child: _isWaitingLoad
                ? _shimmerWidget()
                : _dataArray.isEmpty
                    ? MSXEmptyDataWidget(
                        icon: context
                            .asset(MsximageAsset.assetSvgMsxIconsNoResult),
                      )
                    : Stack(
                        children: [
                          SmartRefresher(
                            enablePullUp: _hasNextPage,
                            enablePullDown: true,
                            controller: _refreshController,
                            onRefresh: () => _refreshData(isRefresh: true),
                            onLoading: () {
                              return _refreshData(isRefresh: false);
                            },
                            child: ListView.builder(
                              controller: _controller,
                              itemCount: _dataArray.length,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(
                                  bottom: 20, left: 20, right: 20, top: 0),
                              itemBuilder: _itemBuilder,
                            ),
                          ),
                          Positioned(
                            bottom: 40,
                            right: 20,
                            child:
                                MSXJCBackToTopWidget(controller: _controller),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  void _handlerSingleTransferRecordTap(MSXPayTransactionModel tx) {
    if (tx.txType == 7) {
      //跳转到入金的订单详情
      if (tx.channelCode == MSXPayKrwRepository.CHANNEL_CODE) {
        //check order statue ,if it is pending then go to payment page
        context.push(MSXPayRouterManifest.MSXPayKrwOrderInfoPage,
            extra: MSXPayOrderRecordInfoArgs(transactionModel: tx));
      } else {
        context.push(MSXPayRouterManifest.MSXPayOrderRecordInfoPage,
            extra: MSXPayOrderRecordInfoArgs(transactionModel: tx));
      }
    } else if (tx.txType == 8) {
      context.push(
          '${MSXPayRouterManifest.MSXPayRemittanceOrderDetail}?txId=${tx.txId}');
    } else if (tx.txType == 9) {
      context.push(MSXPayRouterManifest.MSXPayGatewayTransferInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: tx));
    } else if (tx.txType == 11) {
      //目前只有商家退款
      context.push(MSXPayRouterManifest.MSXPayGatewayTransferInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: tx));
    } else {
      context.push(MSXPayRouterManifest.MSXPayTransferRecordInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(transaction: tx));
    }
  }

  void dispose() {
    _refreshController.dispose();
    _controller.dispose();
    super.dispose();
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
