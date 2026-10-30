import 'package:dartx/dartx.dart';
import 'package:intl/intl.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_dropdown_button.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 新资金账户流水。类型和时间筛选只作用于本页，不改现货账单。
class MSXWalletNewFundingHistoryPage extends StatefulWidget {
  const MSXWalletNewFundingHistoryPage({super.key});

  @override
  State<MSXWalletNewFundingHistoryPage> createState() =>
      _MSXWalletNewFundingHistoryPageState();
}

class _MSXWalletNewFundingHistoryPageState
    extends State<MSXWalletNewFundingHistoryPage> {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);
  late final MSXWalletNewFundingHistoryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(
      MSXWalletNewFundingHistoryController(onLoadSettled: _onLoadSettled),
    );
  }

  @override
  void dispose() {
    Get.delete<MSXWalletNewFundingHistoryController>();
    _refreshController.dispose();
    super.dispose();
  }

  /// 请求结束后收起下拉或上拉。过期结果不改控件，避免旧筛选盖住新状态。
  void _onLoadSettled(MSXNewFundingHistoryLoadResult result) {
    if (!mounted || !result.applied) {
      return;
    }
    if (_refreshController.isRefresh) {
      if (result.success) {
        _refreshController.refreshCompleted();
      } else {
        _refreshController.refreshFailed();
      }
    }
    if (_refreshController.isLoading) {
      if (!result.success) {
        _refreshController.loadFailed();
      } else if (result.hasMore) {
        _refreshController.loadComplete();
      } else {
        _refreshController.loadNoData();
      }
      return;
    }
    if (!result.success) {
      return;
    }
    if (result.hasMore) {
      _refreshController.resetNoData();
    } else {
      _refreshController.loadNoData();
    }
  }

  void _showSideSheet() {
    // 顺序与 MSXNewFundingRecordSideFilter 的声明一致：全部、收入、支出。
    final labels = [
      context.l10n().all,
      context.l10n().wallet_new_funding_income,
      context.l10n().wallet_new_funding_expense,
    ];
    final selectedIndex = _controller.side.value.index;
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetContext) {
        return _NewFundingSideSheet(
          labels: labels,
          selectedIndex: selectedIndex,
          onSelected: (index) {
            Navigator.of(sheetContext).pop();
            _controller.changeSide(
              MSXNewFundingRecordSideFilter.values[index],
            );
          },
        );
      },
    );
  }

  /// 日期弹窗复用近 7/30/90 天筛选。未确认前不改当前查询。
  void _showDateSheet() {
    final current = _controller.dateFilter.value;
    final range =
        current.isUnlimited || current.start == null || current.end == null
            ? getSubtractDay(30)
            : Pair(current.start!, current.end!);
    final content = MSXDateTimeFilterView(
      defaultDateRange: range,
      onReset: () {
        Navigator.of(context).pop();
        _controller.clearDate();
      },
      onDatePicked: (data) {
        Navigator.of(context).pop();
        _controller.applyDate(
          kind: _dateKind(data),
          start: data.startDate,
          end: data.endDate,
        );
      },
    );
    showJCModalBottomSheet(context, context.l10n().date_filter, content, 330);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().wallet_new_funding_history_title,
      ),
      body: Column(
        children: [
          _buildFilters(context),
          MSXCommonDividerLine(
            lineHeight: 0.5,
            color: context.cvColors().borderSubtle,
          ),
          Expanded(child: _buildList(context)),
        ],
      ),
    );
  }

  /// 筛选条：左侧类型，右侧时间。下拉图标与合约记录一致。
  Widget _buildFilters(BuildContext context) {
    final textStyle = context.cvColors().textFirst.s12W500;
    return SizedBox(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
        child: Obx(
          () => Row(
            children: [
              MSXJCDropdownButton(
                title: _sideTitle(context),
                textStyle: textStyle,
                onTap: _showSideSheet,
              ),
              const SizedBox(width: MSXUIConstants.px_16),
              MSXJCDropdownButton(
                title: _dateTitle(context),
                textStyle: textStyle,
                onTap: _showDateSheet,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    return Obx(() {
      final kind = _controller.loadKind.value;
      final items = _controller.records;
      return SmartRefresher(
        controller: _refreshController,
        enablePullDown: true,
        enablePullUp: items.isNotEmpty,
        onRefresh: () => _controller.reload(replaceWithLoading: false),
        onLoading: _controller.loadMore,
        child: _buildListBody(context, kind, items),
      );
    });
  }

  Widget _buildListBody(
    BuildContext context,
    MSXNewFundingHistoryLoadKind kind,
    List<MSXNewFundingRecord> items,
  ) {
    if (kind == MSXNewFundingHistoryLoadKind.loading && items.isEmpty) {
      return Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.cvColors().main,
          ),
        ),
      );
    }
    if (kind == MSXNewFundingHistoryLoadKind.failed && items.isEmpty) {
      return InkWell(
        onTap: () => _controller.reload(replaceWithLoading: true),
        child: MSXEmptyDataWidget(
          prompt: context.l10n().wallet_new_funding_load_failed,
          icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        ),
      );
    }
    if (items.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().wallet_new_funding_no_record,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      );
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) => _buildRecord(context, items[index]),
    );
  }

  /// 单条流水：币种和时间在上，类型、备注、金额左右对齐。不展示状态。
  Widget _buildRecord(BuildContext context, MSXNewFundingRecord record) {
    final labelStyle = context.cvColors().textThird.s14W400;
    final valueStyle = context.cvColors().textFirst.s14W500;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                MSXNewFundingRecordDisplay.currencyTitle(record.currency),
                style: context.cvColors().textFirst.s16W500,
              ),
              const SizedBox(height: 4),
              Text(
                MSXNewFundingRecordDisplay.timeText(record.timestamp),
                style: context.cvColors().textThird.s12W400,
              ),
              const SizedBox(height: 12),
              _recordRow(
                context.l10n().type,
                _sideValue(context, record.side),
                labelStyle,
                valueStyle,
              ),
              _recordRow(
                context.l10n().remark,
                _remarkValue(context, record),
                labelStyle,
                valueStyle,
              ),
              _recordRow(
                context.l10n().amount,
                MSXNewFundingRecordDisplay.amountText(
                  record.amount,
                  record.currency,
                ),
                labelStyle,
                valueStyle,
              ),
            ],
          ),
        ),
        MSXCommonDividerLine(
          lineHeight: 0.5,
          color: context.cvColors().borderSubtle,
        ),
      ],
    );
  }

  Widget _recordRow(
    String label,
    String value,
    TextStyle labelStyle,
    TextStyle valueStyle,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: labelStyle),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: valueStyle,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  MSXNewFundingDateFilterKind _dateKind(MSXFilterDateActionData data) {
    if (data.isLast7) {
      return MSXNewFundingDateFilterKind.last7;
    }
    if (data.isLast30) {
      return MSXNewFundingDateFilterKind.last30;
    }
    if (data.isLast90) {
      return MSXNewFundingDateFilterKind.last90;
    }
    return MSXNewFundingDateFilterKind.range;
  }

  String _sideTitle(BuildContext context) {
    switch (_controller.side.value) {
      case MSXNewFundingRecordSideFilter.all:
        return context.l10n().all;
      case MSXNewFundingRecordSideFilter.income:
        return context.l10n().wallet_new_funding_income;
      case MSXNewFundingRecordSideFilter.expense:
        return context.l10n().wallet_new_funding_expense;
    }
  }

  String _dateTitle(BuildContext context) {
    final filter = _controller.dateFilter.value;
    switch (filter.kind) {
      case MSXNewFundingDateFilterKind.unlimited:
        return context.l10n().wallet_new_funding_any_time;
      case MSXNewFundingDateFilterKind.last7:
        return context.l10n().last_seven_day;
      case MSXNewFundingDateFilterKind.last30:
        return context.l10n().last_month;
      case MSXNewFundingDateFilterKind.last90:
        return context.l10n().last_three_month;
      case MSXNewFundingDateFilterKind.range:
        final format = DateFormat('yyyy-MM-dd');
        final start = filter.start;
        final end = filter.end;
        if (start == null || end == null) {
          return context.l10n().wallet_new_funding_any_time;
        }
        return '${format.format(start)} ${context.l10n().wallet_transfer_to} ${format.format(end)}';
    }
  }

  String _sideValue(BuildContext context, String? side) {
    switch (MSXNewFundingRecordDisplay.sideKindOf(side)) {
      case MSXNewFundingRecordSideKind.income:
        return context.l10n().wallet_new_funding_income;
      case MSXNewFundingRecordSideKind.expense:
        return context.l10n().wallet_new_funding_expense;
      case MSXNewFundingRecordSideKind.unknown:
        return MSXNewFundingRecordDisplay.missing;
    }
  }

  String _remarkValue(BuildContext context, MSXNewFundingRecord record) {
    return MSXNewFundingRecordDisplay.remarkText(
      record,
      label: (kind) => _remarkLabel(context, kind),
      accountName: (kind) => _accountName(context, kind),
      subBizName: (kind) => _subBizName(context, kind),
    );
  }

  String _remarkLabel(
      BuildContext context, MSXNewFundingRecordRemarkKind kind) {
    final l10n = context.l10n();
    switch (kind) {
      case MSXNewFundingRecordRemarkKind.transfer:
        return l10n.wallet_transfer;
      case MSXNewFundingRecordRemarkKind.activityReward:
        return l10n.wallet_new_funding_remark_activity_reward;
      case MSXNewFundingRecordRemarkKind.internalTransfer:
        return l10n.wallet_new_funding_remark_internal_transfer;
      case MSXNewFundingRecordRemarkKind.chainDeposit:
        return l10n.wallet_new_funding_remark_chain_deposit;
      case MSXNewFundingRecordRemarkKind.chainWithdraw:
        return l10n.wallet_new_funding_remark_withdraw;
      case MSXNewFundingRecordRemarkKind.globalRemittance:
        return l10n.wallet_new_funding_remark_global_remittance;
      case MSXNewFundingRecordRemarkKind.cardWithdraw:
        return l10n.wallet_new_funding_remark_card_withdraw;
      case MSXNewFundingRecordRemarkKind.cardTopUp:
        return l10n.wallet_new_funding_remark_card_top_up;
      case MSXNewFundingRecordRemarkKind.ipoRedeem:
        return l10n.wallet_new_funding_remark_ipo_add;
      case MSXNewFundingRecordRemarkKind.ipoSubscribe:
        return l10n.wallet_new_funding_remark_ipo_sub;
      case MSXNewFundingRecordRemarkKind.ipoRefund:
        return l10n.wallet_new_funding_remark_ipo_refund;
      case MSXNewFundingRecordRemarkKind.rebate:
        return l10n.wallet_new_funding_remark_rebate;
      case MSXNewFundingRecordRemarkKind.other:
        return l10n.jc_other;
    }
  }

  String _accountName(BuildContext context, MSXNewFundingAccountKind kind) {
    switch (kind) {
      case MSXNewFundingAccountKind.spot:
        return context.l10n().wallet_crypto_spot_account;
      case MSXNewFundingAccountKind.fund:
        return context.l10n().wallet_new_funding_account;
      case MSXNewFundingAccountKind.rwaSpot:
        return context.l10n().wallet_rwa_spot_tab;
      case MSXNewFundingAccountKind.usdtFutures:
        return context.l10n().wallet_crypto_contract_account;
      case MSXNewFundingAccountKind.rwaContract:
        return context.l10n().wallet_rwa_contract_tab;
    }
  }

  String _subBizName(BuildContext context, MSXNewFundingSubBizKind kind) {
    switch (kind) {
      case MSXNewFundingSubBizKind.blindBox:
        return context.l10n().wallet_new_funding_remark_sub_biz_blind_box;
      case MSXNewFundingSubBizKind.checkIn:
        return context.l10n().wallet_new_funding_remark_sub_biz_check_in;
      case MSXNewFundingSubBizKind.invite:
        return context.l10n().wallet_new_funding_remark_sub_biz_invite;
    }
  }
}

/// 类型筛选列表：顶部拖动条，选项靠左，选中项右侧打勾。不带搜索。
class _NewFundingSideSheet extends StatelessWidget {
  const _NewFundingSideSheet({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: context.cvColors().borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          for (var index = 0; index < labels.length; index++)
            _buildRow(context, index),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, int index) {
    final selected = index == selectedIndex;
    return InkWell(
      onTap: () => onSelected(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                labels[index],
                style: context.font16().copyWith(
                      color: selected
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            if (selected)
              SvgPicture.asset(
                context.asset(
                  MsximageAsset.assetSvgMsxIconsCommonCheckedIcon,
                  noDark: true,
                ),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
