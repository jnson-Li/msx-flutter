import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_spot_trade/msx_track/msx_main_trade_tracker.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_controller/msx_event_transaction_history_controller.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_gain_icon.dart';

/// 事件合约历史持仓
class MSXEventTransactionHistoryPage extends StatefulWidget {
  final MSXEventTradeRealtimeModel? realtimeConfig;

  const MSXEventTransactionHistoryPage({super.key, this.realtimeConfig});

  @override
  State<MSXEventTransactionHistoryPage> createState() => MSXEventTransactionHistoryPageState();
}

class MSXEventTransactionHistoryPageState extends State<MSXEventTransactionHistoryPage>
    with LifecycleAware, LifecycleMixin {
  late MSXEventTransactionHistoryController _controller;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// 总盈亏
  String get _totalProfitLoss {
    final pnl = _controller.eventStatsModel.value?.totalPnl ?? 0;
    if (pnl >= 0) {
      return '+${pnl.toDecimalString(scale: 2)}';
    }
    return pnl.toDecimalString(scale: 2) ?? "0";
  }

  @override
  void initState() {
    super.initState();
    _controller = Get.put(MSXEventTransactionHistoryController());
    _controller.getOrderStats();
    _controller.getOpenOrderList(isRefresh: true, showLoading: true);
  }

  @override
  void dispose() {
    _controller.refreshController.dispose();
    Get.delete<MSXEventTransactionHistoryController>();
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXMainTradeTracker.trackTradeStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'events_contract_order_history',
      );
      _visibleTimestamp = null;
    }
  }

  /// 仅上报一次加载时长
  void _trackLoadTime() {
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXMainTradeTracker.trackTradeLoadTime(
        pageId: 'events_contract_order_history',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
          _trackLoadTime();
        });
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  void _onRefresh() async {
    _controller.getOrderStats();
    _controller.getOpenOrderList(isRefresh: true);
  }

  void _onLoading() async {
    _controller.getOpenOrderList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().event_transaction_history,
      ),
      body: SafeArea(
        child: SmartRefresher(
          controller: _controller.refreshController,
          enablePullUp: true,
          enablePullDown: true,
          onRefresh: _onRefresh,
          onLoading: _onLoading,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTotalProfitLoss(context),
                MSXCommonDividerLine(color: context.cvColors().borderSubtle),
                _buildStatisticsTable(context),
                MSXCommonDividerLine(color: context.cvColors().borderSubtle),
                _buildClosedPositionsSection(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 总盈亏
  Widget _buildTotalProfitLoss(BuildContext context) {
    return Obx(() {
      final eventStatsModel = _controller.eventStatsModel;
      final isProfit = _totalProfitLoss.startsWith('+');
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n().total_profit_loss,
              style: context.cvColors().textFirst.s14W400,
            ),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: _totalProfitLoss,
                    style: (isProfit ? context.cvColors().positive : context.cvColors().negative)
                        .s32W600,
                  ),
                  TextSpan(
                    text: ' USDT',
                    style: (isProfit ? context.cvColors().positive : context.cvColors().negative)
                        .s14W500,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  /// 统计表格
  Widget _buildStatisticsTable(BuildContext context) {
    return Obx(() {
      final eventStatsModel = _controller.eventStatsModel;
      return Padding(
        padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '*${context.l10n().event_transaction_history_data_tip}',
              style: context.cvColors().textDisable.s12W400,
            ),
            const SizedBox(height: 12),
            _buildStatRow(
              context,
              context.l10n().event_futures_count,
              '${eventStatsModel.value?.totalOrders ?? 0}',
            ),
            const SizedBox(height: 8),
            _buildStatRow(
              context,
              context.l10n().winning_rate,
              '${eventStatsModel.value?.winRate ?? 0}',
            ),
            const SizedBox(height: 8),
            _buildStatRow(
              context,
              context.l10n().event_futures_amount,
              '${eventStatsModel.value?.totalStakeAmount?.toDecimalString(scale: 2) ?? 0}',
            ),
            const SizedBox(height: 8),
            _buildStatRow(
              context,
              context.l10n().total_revenue,
              '${eventStatsModel.value?.totalProfit?.toDecimalString(scale: 2) ?? 0}',
            ),
            const SizedBox(height: 8),
            _buildStatRow(
              context,
              context.l10n().total_profit_loss,
              '${eventStatsModel.value?.totalLoss?.toDecimalString(scale: 2) ?? 0}',
            ),
          ],
        ),
      );
    });
  }

  Widget _buildStatRow(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.cvColors().textSecond.s12W400,
        ),
        Text(
          value,
          style: (valueColor ?? context.cvColors().textFirst).s12W500,
        ),
      ],
    );
  }

  /// 平仓历史区域
  Widget _buildClosedPositionsSection(BuildContext context) {
    return Obx(() {
      final historyList = _controller.historyList;
      if (historyList.isEmpty) return const MSXEmptyDataWidget();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            Text(
              context.l10n().event_poistion_closed,
              style: context.cvColors().textFirst.s16W600,
            ),
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: historyList.length,
              separatorBuilder: (context, index) =>
                  MSXCommonDividerLine(color: context.cvColors().borderSubtle),
              itemBuilder: (context, index) {
                final item = historyList[index];
                if (item == null) return const SizedBox.shrink();
                return _buildHistoryItem(context, item);
              },
            ),
          ],
        ),
      );
    });
  }

  /// 平仓历史列表item
  Widget _buildHistoryItem(BuildContext context, MSXEventTradeOrderData model) {
    final isGain = (model.pnl ?? 0) >= 0;
    final pnlStr = isGain
        ? '+${model.pnl?.toDecimalString(scale: 2) ?? '0'} USDT'
        : '${model.pnl?.toDecimalString(scale: 2) ?? '0'} USDT';
    return Column(
      children: [
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                MSXEventGainIcon(isGain: isGain),
                const SizedBox(width: 4),
                Text(
                  model.symbol?.replaceAll("_", "").toUpperCase() ?? '--',
                  style: context.cvColors().textFirst.s14W600,
                ),
              ],
            ),
            Text(
              pnlStr,
              style: (isGain ? context.cvColors().positive : context.cvColors().negative).s14W600,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildInfoColumn(
                context,
                '${context.l10n().jc_money} (USDT)',
                model.stakeAmount?.toDecimalString(scale: 2) ?? '--',
                CrossAxisAlignment.start,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildInfoColumn(
                context,
                context.l10n().opening_price,
                model.strikePrice?.toDecimalString(scale: 2) ?? '--',
                CrossAxisAlignment.start,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildInfoColumn(
                context,
                context.l10n().opening_time,
                _formatTime(model.createdTime),
                CrossAxisAlignment.end,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // 第三行: Bonus Payment Rate | Closing Price | Closing Time
        Row(
          children: [
            Expanded(
              child: _buildInfoColumn(
                context,
                context.l10n().payment_rate,
                '${((model.payoutRate ?? 0) * 100).toStringAsFixed(0)}%',
                CrossAxisAlignment.start,
                valueColor: context.cvColors().positive,
              ),
            ),
            Expanded(
              child: _buildInfoColumn(
                context,
                context.l10n().closing_price,
                model.settlePrice?.toDecimalString(scale: 2) ?? '--',
                CrossAxisAlignment.start,
              ),
            ),
            Expanded(
              child: _buildInfoColumn(
                context,
                context.l10n().closing_time,
                _formatTime(model.settleTime),
                CrossAxisAlignment.end,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  String _formatTime(int? timestamp) {
    if (timestamp == null) return '--';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }

  Widget _buildInfoColumn(
    BuildContext context,
    String label,
    String value,
    CrossAxisAlignment alignment, {
    Color? valueColor,
  }) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: context.cvColors().textSecond.s10W400,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: (valueColor ?? context.cvColors().textFirst).s14W400,
        ),
      ],
    );
  }
}
