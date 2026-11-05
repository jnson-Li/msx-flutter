import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCardCapitalRecords extends StatefulWidget {
  final String cardId;
  const MSXCardCapitalRecords({super.key, required this.cardId});

  @override
  State<StatefulWidget> createState() {
    return MSX_JuCardCapitalRecordsState();
  }
}

class MSX_JuCardCapitalRecordsState extends State<MSXCardCapitalRecords> {
  int pageNo = 1;
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  ///资金记录
  List<MSXTransactionRecord>? _mMSXCardRecrods = [];
  int pageCount = 1;
  bool _isWaitting = true;
  String? _currentTypeDisplayName;
  List<String> filterItemText = [];
  late DateTime _startTime, _endTime;
  String? _currentStatusDisplayName;
  String? _type = '';
  String? _status = '';

  @override
  void initState() {
    super.initState();
    var last90 = getSubtractDay(90);
    _startTime = last90.first;
    _endTime = last90.second.add(const Duration(days: 1));
    requestMSXCardRecords();
  }

  @override
  Widget build(BuildContext context) {
    if (filterItemText.isEmpty) {
      filterItemText = [
        context.l10n().all_coin,
        context.l10n().all_type,
        context.l10n().last_three_month
      ];
    }
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_card_funding_records,
      ),
      body: Column(
        children: [
          topWidget(),
          Expanded(
            child: SmartRefresher(
                controller: _refreshController,
                enablePullUp: pageCount > pageNo,
                enablePullDown: true,
                onRefresh: () {
                  pageNo = 1;
                  _onRefresh();
                },
                onLoading: () {
                  pageNo++;
                  _onLoad();
                },
                child: _isWaitting
                    ? const MSXQuotaShimmerWidget()
                    : (_mMSXCardRecrods.isEmptyOrNull)
                        ? const MSXEmptyDataWidget()
                        : ListView.separated(
                            itemCount: _mMSXCardRecrods?.length ?? 0,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemBuilder: (BuildContext context, int index) {
                              return ((index + 1) == _mMSXCardRecrods?.length)
                                  ? Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12.0),
                                      child: _recordItem(index),
                                    )
                                  : _recordItem(index);
                            },
                            separatorBuilder:
                                (BuildContext context, int index) =>
                                    const SizedBox.shrink(),
                          )),
          )
        ],
      ),
    );
  }

  void _onRefresh() {
    requestMSXCardRecords();
  }

  void _onLoad() {
    requestMSXCardRecords(isRefrehs: false);
  }

  void requestMSXCardRecords({bool isRefrehs = true}) {
    final format = DateFormat('yyyy-MM-dd');

    MSXCardRepository()
        .requestMSXCardRecords(widget.cardId, pageNo, 10, _type, _status,
            format.format(_startTime), format.format(_endTime))
        .then((value) {
      _finishLoad();
      setState(() {
        _isWaitting = false;
        pageCount = value?.pageCount ?? 1;
        if (isRefrehs) {
          _mMSXCardRecrods = value?.items;
        } else {
          _mMSXCardRecrods?.addAll(value?.items ?? []);
        }
      });
    }).onError((error, stackTree) {
      _isWaitting = false;
      _refreshController.refreshCompleted();
      MSXLoading.dismiss();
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

  Widget topWidget() {
    return Padding(
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 8),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              tapFilterType();
            },
            child: Row(
              children: [
                Text(_currentTypeDisplayName ?? context.l10n().all_type,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textSecond)),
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
                  _currentStatusDisplayName ?? context.l10n().msx_pay_all_status,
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
    );
  }

  ///jucard 记录子项
  Widget _recordItem(int index) {
    if (_mMSXCardRecrods == null || _mMSXCardRecrods!.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    MSXTransactionRecord? record = _mMSXCardRecrods?[index];
    return SizedBox(
      height: 72,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
              width: 24,
              height: 24,
              getFoundTypeIcon(context, record?.type ?? ''),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn)),
          const SizedBox(
            width: 16,
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 66,
                child: Text(
                  getFoundType(record?.type ?? ''),
                  style: context.cvColors().textFirst.s14W500.copyWith(
                        overflow: TextOverflow.ellipsis,
                      ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(
                height: 2,
              ),
              Text(
                record?.transactionTime ?? '',
                style: context.cvColors().textThird.s12W400,
              ),
            ],
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${MSX_CARD_CAPITAL_PAYMENT == record?.type || MSX_CARD_CAPITAL_FEE == record?.type ? '-' : '+'} ${getAmount(record)} ${record?.currency?.toUpperCase()}',
                  style: context.cvColors().textFirst.s14W500,
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  getFoundState(record?.status ?? ''),
                  style: record?.status == FAILURE
                      ? context.cvColors().red.s12W400
                      : context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          )
        ],
      ).intoPadding(padding: const EdgeInsets.only(left: 16, right: 16)),
    );
  }

  String? getAmount(MSXTransactionRecord? record) {
    return record?.amount
        ?.toDecimalString(scale: 4, mode: MSXRoundingMode.truncate);
  }

  void tapFilterType() {
    _currentTypeDisplayName =
        _currentTypeDisplayName ?? context.l10n().all_type;
    final List<String> titles = [
      context.l10n().all_type,
      context.l10n().msx_pay_deposit,
      context.l10n().msx_card_transaction_consume,
      context.l10n().msx_card_transaction_refund,
      context.l10n().pre_licensing_fee
    ];

    int selectedIndex =
        titles.lastIndexWhere((element) => element == _currentTypeDisplayName);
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
              _type = null;
              _currentTypeDisplayName = context.l10n().all_type;
            } else if (index == 1) {
              _type = TOPUP;
              _currentTypeDisplayName = context.l10n().msx_pay_deposit;
            } else if (index == 2) {
              _type = PAYMENT;
              _currentTypeDisplayName =
                  context.l10n().msx_card_transaction_consume;
            } else if (index == 3) {
              _type = REFUND;
              _currentTypeDisplayName =
                  context.l10n().msx_card_transaction_refund;
            } else if (index == 4) {
              _type = FEE;
              _currentTypeDisplayName = context.l10n().pre_licensing_fee;
            }
            _onRefresh();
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
      context.l10n().msx_pay_in_progress,
      context.l10n().success,
      context.l10n().msx_pay_fail
    ];

    int selectedIndex = titles
        .lastIndexWhere((element) => element == _currentStatusDisplayName);
    showItemChooseDialog(context,
            list: titles,
            selectedIndex: selectedIndex,
            maxShowCount: 4,
            isShowDividerLine: true)
        .then((value) {
      setState(() {
        final int index = value["index"];
        if (selectedIndex != index) {
          setState(() {
            if (index == 0) {
              _status = null;
              _currentStatusDisplayName = context.l10n().msx_pay_all_status;
            } else if (index == 1) {
              _status = PENDING;
              _currentStatusDisplayName = context.l10n().msx_pay_in_progress;
            } else if (index == 2) {
              _status = COMPLETED;
              _currentStatusDisplayName = context.l10n().success;
            } else if (index == 3) {
              _status = FAILURE;
              _currentStatusDisplayName = context.l10n().msx_pay_fail;
            }
            _onRefresh();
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
            _endTime = _endTime.add(const Duration(days: 1));
          } else if (t.isLast30) {
            dateFilterText = context.l10n().last_month;
            _endTime = _endTime.add(const Duration(days: 1));
          } else if (t.isLast90) {
            dateFilterText = context.l10n().last_three_month;
            _endTime = _endTime.add(const Duration(days: 1));
          } else {
            final dft = DateFormat("MM-dd");
            dateFilterText =
                "${dft.format(t.startDate)};${dft.format(t.endDate)}";
          }
          filterItemText[2] = dateFilterText;
        });
        context.pop();
        _onRefresh();
        // _onFilterRefresh();
      },
    );
    showJCModalBottomSheet(
        context, context.l10n().date_filter, content, 280 + 12);
  }

  ///type类型
  String getFoundType(String type) {
    if (type == MSX_CARD_CAPITAL_TOPUP) {
      return context.l10n().msx_pay_deposit;
    } else if (type == MSX_CARD_CAPITAL_PAYMENT) {
      return context.l10n().msx_card_landing_consume;
    } else if (type == MSX_CARD_CAPITAL_REFUND) {
      return context.l10n().msx_card_transaction_refund;
    } else if (type == MSX_CARD_CAPITAL_FEE) {
      return context.l10n().pre_licensing_fee;
    }
    return context.l10n().msx_pay_recharge;
  }

  ///type类型对应图标
  String getFoundTypeIcon(BuildContext context, String type) {
    if (type == MSX_CARD_CAPITAL_TOPUP) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon,
          noDark: true);
    } else if (type == MSX_CARD_CAPITAL_PAYMENT) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon,
          noDark: true);
    } else if (type == MSX_CARD_CAPITAL_REFUND) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon,
          noDark: true);
    } else if (type == MSX_CARD_CAPITAL_FEE) {
      return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon,
          noDark: true);
    }
    return context.asset(MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon,
        noDark: true);
  }

  String getFoundState(String status) {
    if (status == MSX_CARD_CAPITAL_PENDING) {
      return context.l10n().msx_pay_in_progress;
    } else if (status == MSX_CARD_CAPITAL_COMPLETED) {
      return context.l10n().success;
    } else if (status == FAILURE) {
      return context.l10n().msx_pay_fail;
    }
    return '';
  }
}
