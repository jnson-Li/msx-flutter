import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:dartx/dartx.dart';
import 'package:intl/intl.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_date_filter_view.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_bill_detail.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_record_tile.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_tabSize_indicator.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

typedef MSXFundingBillDetailOpener = void Function(
  BuildContext context, {
  required String type,
  required String bizId,
  required bool fromHistory,
});

/// 资金记录页面（V2）：提供 10 个横向可滑业务 Tab、胶囊时间筛选及双行四象限流水列表。
class MSXWalletNewFundingHistoryPage extends StatefulWidget {
  const MSXWalletNewFundingHistoryPage({
    super.key,
    this.repository,
    this.corporateActionRepository,
    this.initialTab = MSXFundingHistoryTab.overview,
    this.onOpenBillDetail,
  });

  final MSXWalletRepository? repository;

  /// 公司行动现金流水仓库；为空时使用真实接口，测试可注入假仓库
  final MSXCorporateActionRepository? corporateActionRepository;
  final MSXFundingHistoryTab initialTab;
  final MSXFundingBillDetailOpener? onOpenBillDetail;

  @override
  State<MSXWalletNewFundingHistoryPage> createState() =>
      _MSXWalletNewFundingHistoryPageState();
}

class _MSXWalletNewFundingHistoryPageState
    extends State<MSXWalletNewFundingHistoryPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final MSXWalletNewFundingHistoryController _controller;

  /// 各可见业务 Tab 独立维护下拉刷新与上拉加载控件，避免横滑切换时刷新状态互相串扰。
  final Map<MSXFundingHistoryTab, RefreshController> _refreshControllers = {
    for (final tab in MSXFundingHistoryTab.visibleTabs)
      tab: RefreshController(initialRefresh: false),
  };

  @override
  void initState() {
    super.initState();
    final initialTab = widget.initialTab.visibleOrDefault;
    _tabController = TabController(
      length: MSXFundingHistoryTab.visibleTabs.length,
      initialIndex: MSXFundingHistoryTab.visibleTabs.indexOf(initialTab),
      vsync: this,
    )..addListener(_handleTabControllerChanged);
    _controller = Get.put(
      MSXWalletNewFundingHistoryController(
        repository: widget.repository,
        corporateActionRepository: widget.corporateActionRepository,
        // 传回退后的可见 Tab：外部传入被隐藏的 Tab（如空投）时，顶部 Tab 和加载的数据保持一致
        initialTab: initialTab,
        onLoadSettled: _onLoadSettled,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabControllerChanged);
    _tabController.dispose();
    Get.delete<MSXWalletNewFundingHistoryController>();
    for (final refreshController in _refreshControllers.values) {
      refreshController.dispose();
    }
    super.dispose();
  }

  /// 同步点击 TabBar 与左右横滑 TabBarView 的激活索引，按需触发目标 Tab 懒加载。
  void _handleTabControllerChanged() {
    if (!mounted) {
      return;
    }
    final nextTab = MSXFundingHistoryTab.visibleTabs[_tabController.index];
    if (_controller.activeTab.value != nextTab) {
      _controller.selectTab(nextTab);
    }
  }

  /// 请求结束后收起对应 Tab 的下拉或上拉控件；已被新筛选或翻页淘汰的结果忽略不改。
  void _onLoadSettled(MSXNewFundingHistoryLoadResult result) {
    if (!mounted || !result.applied) {
      return;
    }
    final refreshController = _refreshControllers[result.tab];
    if (refreshController == null) {
      return;
    }
    if (refreshController.isRefresh) {
      if (result.success) {
        refreshController.refreshCompleted();
      } else {
        refreshController.refreshFailed();
      }
    }
    if (refreshController.isLoading) {
      if (!result.success) {
        refreshController.loadFailed();
      } else if (result.hasMore) {
        refreshController.loadComplete();
      } else {
        refreshController.loadNoData();
      }
      return;
    }
    if (!result.success) {
      return;
    }
    if (result.hasMore) {
      refreshController.resetNoData();
    } else {
      refreshController.loadNoData();
    }
  }

  /// 日期弹窗复用近 7/30/90 天与自定义范围组件，未确认前不改动当前查询状态。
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

  /// 跳转充提账单详情：与旧现货账单页保持一致（充值 type=1，提现 type=2 且带 fromHistory=true）。
  void _openBillDetail(
    BuildContext context, {
    required String type,
    required String bizId,
    required bool fromHistory,
  }) {
    final customOpener = widget.onOpenBillDetail;
    if (customOpener != null) {
      customOpener(
        context,
        type: type,
        bizId: bizId,
        fromHistory: fromHistory,
      );
      return;
    }
    if (context.findAncestorWidgetOfExactType<InheritedGoRouter>() != null) {
      if (type == '1' && !fromHistory) {
        openDepositDetail(context, bizId);
      } else {
        context.push(
          MSXWalletMainRouters.spotBillDetailPage(
            type,
            bizId,
            fromHistory: fromHistory,
          ),
        );
      }
      return;
    }
    Navigator.of(context).push(
      MSXPerformancePageRoute(
        builder: (_) => MSXWalletSpotBillDetail(
          type: type,
          bizId: bizId,
          fromHistory: fromHistory,
          neepPopRoot: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 页面整体骨架：顶部导航栏、横向可滑业务 Tab、底部分割线、时间胶囊筛选栏与横滑列表区。
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().wallet_new_funding_history_title,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTabs(context),
          MSXCommonDividerLine(
            lineHeight: 0.5,
            color: colors.borderSubtle,
          ),
          _buildTimeFilterBar(context),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const BouncingScrollPhysics(),
              children: [
                for (final tab in MSXFundingHistoryTab.visibleTabs)
                  _FundingHistoryTabBody(
                    key: PageStorageKey<MSXFundingHistoryTab>(tab),
                    tab: tab,
                    controller: _controller,
                    refreshController: _refreshControllers[tab]!,
                    itemBuilder: (itemContext, item) =>
                        _buildHistoryItem(itemContext, item),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 顶部业务分类 TabBar：采用 16px 字号、底部居中短横线指示器，支持横向滚动与页面横滑联动。
  Widget _buildTabs(BuildContext context) {
    final colors = context.cvColors();
    return SizedBox(
      height: 40,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        dividerHeight: 0,
        indicatorWeight: 0.1,
        indicatorSize: TabBarIndicatorSize.label,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
        labelPadding: const EdgeInsets.only(right: 24),
        labelColor: colors.textFirst,
        unselectedLabelColor: colors.textThird,
        labelStyle: colors.textFirst.s16W600,
        unselectedLabelStyle: colors.textThird.s16W400,
        indicator: MSXTabSizeIndicator(
          wantWidth: 16,
          borderSide: BorderSide(
            width: 2,
            color: colors.textFirst,
          ),
        ),
        tabs: [
          for (final tab in MSXFundingHistoryTab.visibleTabs)
            Tab(text: _tabTitle(context, tab), height: 36),
        ],
      ),
    );
  }

  /// 时间筛选栏：移除旧版「全部/收支」选择器，仅保留左对齐浅灰圆角胶囊时间筛选按钮。
  Widget _buildTimeFilterBar(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.px_16,
        12,
        MSXUIConstants.px_16,
        4,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Obx(
          () => Material(
            color: colors.container,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: _showDateSheet,
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _dateTitle(context),
                      style: colors.textFirst.s12W500,
                    ),
                    const SizedBox(width: 4),
                    SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxIconsIconArrowDown,
                        noDark: true,
                      ),
                      colorFilter: ColorFilter.mode(
                        colors.textFirst,
                        BlendMode.srcIn,
                      ),
                      width: 12,
                      height: 12,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 将异构流水/充提/划转记录映射为统一的双行四象限视图模型并渲染列表项。
  Widget _buildHistoryItem(BuildContext context, MSXFundingHistoryItem item) {
    // 公司行动记录：使用设计稿专属行样式（标题为「代码 - 记录类型」，金额固定为收入色）。
    if (item is MSXCorporateActionRecord) {
      return MSXCorporateActionRecordTile(record: item);
    }
    if (item is MSXFundingHistoryFundItem) {
      final record = item.record;
      final l10n = context.l10n();
      final category = MSXNewFundingRecordDisplay.categoryOf(record);
      final title = _fundCategoryTitle(context, category);
      final amount = MSXNewFundingRecordDisplay.signedAmountText(
        amount: record.amount,
        currency: record.currency,
        sign: MSXNewFundingRecordDisplay.amountSignOfRecord(record),
      );
      final subtitle = MSXNewFundingRecordDisplay.subtitleOf(
        record,
        titleText: title,
        rebatePrefix: l10n.wallet_new_funding_remark_rebate,
        accountName: (kind) => _accountName(context, kind),
        subBizName: (kind) => _subBizName(context, kind),
        stateLabel: (kind) => _fundStateLabel(context, kind),
        xcardSystemAdjustmentText:
            l10n.wallet_new_funding_xcard_system_adjustment,
        xcardTailPrefix: l10n.wallet_new_funding_xcard_tail_prefix,
        xcardTransferToPrefix: l10n.wallet_new_funding_xcard_transfer_to_prefix,
        xcardCashbackSuffix: l10n.wallet_new_funding_xcard_cashback_suffix,
      );
      return _buildTwoLineRow(
        context,
        title: title,
        amount: amount,
        time: MSXNewFundingRecordDisplay.timeText(record.timestamp),
        subtitle: subtitle,
      );
    }
    if (item is MSXFundingHistoryDepositItem) {
      final record = item.record;
      final l10n = context.l10n();
      final title = record.isInternalTransfer
          ? l10n.wallet_new_funding_internal_transfer_in
          : l10n.wallet_recharge;
      final amount = MSXNewFundingRecordDisplay.signedAmountText(
        amount: record.amount,
        currency: record.currency,
        sign: MSXFundingAmountSign.plus,
      );
      final subtitle = _depositSubtitle(context, record);
      final orderId = record.id;
      return _buildTwoLineRow(
        context,
        title: title,
        amount: amount,
        time: MSXNewFundingRecordDisplay.timeText(record.createdTimes),
        subtitle: subtitle,
        onTap: orderId != null && orderId.isNotEmpty
            ? () => _openBillDetail(
                  context,
                  type: '1',
                  bizId: orderId,
                  fromHistory: false,
                )
            : null,
      );
    }
    if (item is MSXFundingHistoryWithdrawItem) {
      final record = item.record;
      final l10n = context.l10n();
      final title = record.isInternalTransfer
          ? l10n.wallet_new_funding_internal_transfer_out
          : l10n.wallet_withdrawal;
      final amount = MSXNewFundingRecordDisplay.signedAmountText(
        amount: record.amount,
        currency: record.currency,
        sign: MSXFundingAmountSign.minus,
      );
      final subtitle = _withdrawSubtitle(context, record);
      final orderId = record.id;
      return _buildTwoLineRow(
        context,
        title: title,
        amount: amount,
        time: MSXNewFundingRecordDisplay.timeText(record.createdTimes),
        subtitle: subtitle,
        onTap: orderId != null && orderId.isNotEmpty
            ? () => _openBillDetail(
                  context,
                  type: '2',
                  bizId: orderId,
                  fromHistory: true,
                )
            : null,
      );
    }
    if (item is MSXFundingHistoryTransferItem) {
      final record = item.record;
      final title = context.l10n().wallet_transfer;
      final amount = MSXNewFundingRecordDisplay.signedAmountText(
        amount: record.amount,
        currency: record.currency,
        sign: record.amountSign,
      );
      final subtitle = record.bizType == null && record.toBizType == null
          ? MSXNewFundingRecordDisplay.missing
          : '${_transferAccountName(context, record.bizType)} > ${_transferAccountName(context, record.toBizType)}';
      return _buildTwoLineRow(
        context,
        title: title,
        amount: amount,
        time: MSXNewFundingRecordDisplay.timeText(record.createdTime),
        subtitle: subtitle,
      );
    }
    return const SizedBox.shrink();
  }

  static const Color _plusAmountColor = Color(0xFF22C55E);
  static const Color _minusAmountColor = Color(0xFFEF4444);

  /// 按最终展示金额的前缀符号决定金额与币种文字颜色：
  /// `+` 使用 `#22C55E`，`-`（排除缺失占位 `--`）使用 `#EF4444`，零值无符号及占位文案使用 `textFirst`。
  Color _amountTextColor(BuildContext context, String amount) {
    if (amount.startsWith('+')) {
      return _plusAmountColor;
    }
    if (amount.startsWith('-') && !amount.startsWith('--')) {
      return _minusAmountColor;
    }
    return context.cvColors().textFirst;
  }

  /// 双行四象限列表项布局：
  /// 第一行左侧 16px 主标题、右侧 14px 金额与币种（`+` 为 `#22C55E`，`-` 为 `#EF4444`，零值或占位为 `textFirst`）；
  /// 第二行左侧 12px 时间、右侧 12px 单行省略备注/状态/方向。
  Widget _buildTwoLineRow(
    BuildContext context, {
    required String title,
    required String amount,
    required String time,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    final colors = context.cvColors();
    final amountColor = _amountTextColor(context, amount);
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: colors.textFirst.s16W500,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    amount,
                    style: amountColor.s14W500,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    time,
                    style: colors.textThird.s12W400,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: colors.textThird.s12W400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        MSXCommonDividerLine(
          lineHeight: 0.5,
          color: colors.borderSubtle,
        ),
      ],
    );
    if (onTap == null) {
      return content;
    }
    return InkWell(
      onTap: onTap,
      child: content,
    );
  }

  String _depositSubtitle(
      BuildContext context, MSXFundingDepositRecord record) {
    if (record.isInternalTransfer) {
      final sender = record.address ?? record.memo;
      if (sender != null && sender.isNotEmpty) {
        return sender;
      }
    }
    final statusText = getSpotDepositStatus(context, record.status);
    return statusText.isNotEmpty
        ? statusText
        : MSXNewFundingRecordDisplay.missing;
  }

  String _withdrawSubtitle(
    BuildContext context,
    MSXFundingWithdrawRecord record,
  ) {
    if (record.isInternalTransfer) {
      final target = record.address ?? record.memo;
      if (target != null && target.isNotEmpty) {
        return context.l10n().wallet_new_funding_transfer_to_target(target);
      }
    }
    final statusText = getSpotWithdrawStatus(context, record.status);
    return statusText.isNotEmpty
        ? statusText
        : MSXNewFundingRecordDisplay.missing;
  }

  /// 顶部 10 个业务 Tab 标题本地化映射。
  String _tabTitle(BuildContext context, MSXFundingHistoryTab tab) {
    final l10n = context.l10n();
    switch (tab) {
      case MSXFundingHistoryTab.overview:
        return l10n.wallet_overview;
      case MSXFundingHistoryTab.deposit:
        return l10n.wallet_recharge;
      case MSXFundingHistoryTab.withdraw:
        return l10n.wallet_withdrawal;
      case MSXFundingHistoryTab.transfer:
        return l10n.wallet_transfer;
      case MSXFundingHistoryTab.xcard:
        return l10n.wallet_new_funding_tab_xcard;
      case MSXFundingHistoryTab.preIpo:
        return l10n.wallet_new_funding_tab_pre_ipo;
      case MSXFundingHistoryTab.activityReward:
        return l10n.wallet_new_funding_remark_activity_reward;
      case MSXFundingHistoryTab.rebate:
        return l10n.wallet_new_funding_remark_rebate;
      case MSXFundingHistoryTab.airdrop:
        return l10n.launchpad_airdrop;
      case MSXFundingHistoryTab.corporateAction:
        return l10n.wallet_new_funding_tab_corporate_action;
    }
  }

  /// 流水业务分类与左上角主标题的多语言映射。
  String _fundCategoryTitle(
    BuildContext context,
    MSXNewFundingRecordCategory category,
  ) {
    final l10n = context.l10n();
    switch (category) {
      case MSXNewFundingRecordCategory.transfer:
        return l10n.wallet_transfer;
      case MSXNewFundingRecordCategory.chainDeposit:
        return l10n.wallet_recharge;
      case MSXNewFundingRecordCategory.chainWithdraw:
        return l10n.wallet_withdrawal;
      case MSXNewFundingRecordCategory.internalTransferIn:
        return l10n.wallet_new_funding_internal_transfer_in;
      case MSXNewFundingRecordCategory.internalTransferOut:
        return l10n.wallet_new_funding_internal_transfer_out;
      case MSXNewFundingRecordCategory.internalTransfer:
        return l10n.wallet_new_funding_remark_internal_transfer;
      case MSXNewFundingRecordCategory.xcardRechargeCard:
      case MSXNewFundingRecordCategory.xcardFirstRecharge:
        return l10n.wallet_new_funding_xcard_recharge_card_title;
      case MSXNewFundingRecordCategory.xcardWithdraw:
        return l10n.wallet_new_funding_xcard_withdraw_title;
      case MSXNewFundingRecordCategory.xcardGlobalRemittance:
        return l10n.wallet_new_funding_xcard_global_remittance_title;
      case MSXNewFundingRecordCategory.xcardManualRecharge:
        return l10n.wallet_new_funding_xcard_manual_recharge_title;
      case MSXNewFundingRecordCategory.xcardCashback:
        return l10n.wallet_new_funding_xcard_cashback_title;
      case MSXNewFundingRecordCategory.xcardSupremeGift:
        return l10n.wallet_new_funding_xcard_supreme_gift_title;
      case MSXNewFundingRecordCategory.xcardOther:
        return l10n.wallet_new_funding_tab_xcard;
      case MSXNewFundingRecordCategory.ipoSubscribe:
        return l10n.wallet_new_funding_ipo_subscribe_title;
      case MSXNewFundingRecordCategory.ipoRedeem:
        return l10n.wallet_new_funding_ipo_redeem_title;
      case MSXNewFundingRecordCategory.ipoRefund:
        return l10n.wallet_new_funding_ipo_refund_title;
      case MSXNewFundingRecordCategory.ipoOther:
        return l10n.wallet_new_funding_tab_pre_ipo;
      case MSXNewFundingRecordCategory.activityReward:
        return l10n.wallet_new_funding_reward_welfare_title;
      case MSXNewFundingRecordCategory.rebate:
        return l10n.wallet_new_funding_rebate_invite_title;
      case MSXNewFundingRecordCategory.airdrop:
        return l10n.launchpad_airdrop;
      case MSXNewFundingRecordCategory.other:
        return l10n.jc_other;
    }
  }

  String _fundStateLabel(
    BuildContext context,
    MSXNewFundingRecordStateKind kind,
  ) {
    final l10n = context.l10n();
    switch (kind) {
      case MSXNewFundingRecordStateKind.pending:
        return l10n.finance_state_pending;
      case MSXNewFundingRecordStateKind.success:
        return l10n.success;
      case MSXNewFundingRecordStateKind.failure:
        return l10n.failed;
      case MSXNewFundingRecordStateKind.unknown:
        return MSXNewFundingRecordDisplay.missing;
    }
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

  String _transferAccountName(BuildContext context, String? type) {
    switch (type?.trim().toUpperCase()) {
      case 'SPOT':
      case 'RWA_SPOT':
        return context.l10n().spot_account;
      case 'FUTURES_U':
      case 'FUTURES_RWA_U':
        return context.l10n().partner_console_futures_account;
      default:
        return getTransferAccount(context, type);
    }
  }

  String _accountName(BuildContext context, MSXNewFundingAccountKind kind) {
    switch (kind) {
      case MSXNewFundingAccountKind.spot:
        return context.l10n().spot_account;
      case MSXNewFundingAccountKind.fund:
        return context.l10n().wallet_new_funding_account;
      case MSXNewFundingAccountKind.rwaSpot:
        return context.l10n().spot_account;
      case MSXNewFundingAccountKind.usdtFutures:
        return context.l10n().partner_console_futures_account;
      case MSXNewFundingAccountKind.rwaContract:
        return context.l10n().partner_console_futures_account;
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

/// 单个业务 Tab 的列表容器：保活已挂载的滚动位置，响应自身 Tab 的加载、空态、失败重试与列表更新。
class _FundingHistoryTabBody extends StatefulWidget {
  const _FundingHistoryTabBody({
    super.key,
    required this.tab,
    required this.controller,
    required this.refreshController,
    required this.itemBuilder,
  });

  final MSXFundingHistoryTab tab;
  final MSXWalletNewFundingHistoryController controller;
  final RefreshController refreshController;
  final Widget Function(BuildContext context, MSXFundingHistoryItem item)
      itemBuilder;

  @override
  State<_FundingHistoryTabBody> createState() => _FundingHistoryTabBodyState();
}

class _FundingHistoryTabBodyState extends State<_FundingHistoryTabBody>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // TabBarView 横滑将相邻子页推入视口时按需触发懒加载，已加载或请求中时自动跳过。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller.ensureLoaded(widget.tab);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 监听当前 Tab 专属的加载状态与记录列表，隔离其他 Tab 的状态刷新。
    return Obx(() {
      final kind = widget.controller.loadKindOf(widget.tab).value;
      final items = widget.controller.itemsOf(widget.tab);
      return SmartRefresher(
        controller: widget.refreshController,
        enablePullDown: true,
        enablePullUp:
            items.isNotEmpty && widget.tab != MSXFundingHistoryTab.airdrop,
        onRefresh: () => widget.controller.reload(
          tab: widget.tab,
          replaceWithLoading: false,
        ),
        onLoading: () => widget.controller.loadMore(tab: widget.tab),
        child: _buildBody(context, kind, items),
      );
    });
  }

  /// 分支渲染列表区：首屏加载中、加载失败点击重试、空状态「暂无资金记录」与正常列表。
  Widget _buildBody(
    BuildContext context,
    MSXNewFundingHistoryLoadKind kind,
    List<MSXFundingHistoryItem> items,
  ) {
    // 首屏列表加载：与全局/下拉刷新同源的 Logo 描边动画，避免 Material 转圈。
    if (kind == MSXNewFundingHistoryLoadKind.loading && items.isEmpty) {
      return const Center(child: MSXLogoLoadingIndicator());
    }
    if (kind == MSXNewFundingHistoryLoadKind.failed && items.isEmpty) {
      return InkWell(
        onTap: () => widget.controller.reload(
          tab: widget.tab,
          replaceWithLoading: true,
        ),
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
      itemBuilder: (itemContext, index) =>
          widget.itemBuilder(itemContext, items[index]),
    );
  }
}
