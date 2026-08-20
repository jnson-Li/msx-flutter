import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_time_countdown_widget.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_widget.dart';

/// 现货交易集合竞价提示组件
class MSXSpotListingTipWidget extends StatefulWidget {
  final MSXSpotMarketConfig? currentSymbolConfig;
  final int? systemTime;

  const MSXSpotListingTipWidget({
    super.key,
    required this.currentSymbolConfig,
    this.systemTime,
  });

  @override
  State<MSXSpotListingTipWidget> createState() => MSXSpotListingTipWidgetState();
}

class MSXSpotListingTipWidgetState extends State<MSXSpotListingTipWidget> {
  Timer? _boundaryTimer;

  @override
  void initState() {
    super.initState();
    _scheduleTenMinuteBoundaryRefresh();
  }

  @override
  void didUpdateWidget(MSXSpotListingTipWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentSymbolConfig?.listingEndTime !=
            widget.currentSymbolConfig?.listingEndTime ||
        oldWidget.systemTime != widget.systemTime) {
      _scheduleTenMinuteBoundaryRefresh();
    }
  }

  @override
  void dispose() {
    _boundaryTimer?.cancel();
    _boundaryTimer = null;
    super.dispose();
  }

  void _scheduleTenMinuteBoundaryRefresh() {
    _boundaryTimer?.cancel();

    final config = widget.currentSymbolConfig;
    if (config == null) return;

    final currentTimeMs = widget.systemTime ?? DateTime.now().millisecondsSinceEpoch;
    final listingEndTimeMs = config.listingEndTime ?? 0;
    final timeUntilOpenMs = listingEndTimeMs - currentTimeMs;

    const tenMinutesMs = 600000;

    if (timeUntilOpenMs <= 0) {
      // Already passed, just rebuild to show "等待开盘"
      if (mounted) setState(() {});
      return;
    }

    // Decide next boundary: first 10-minute mark if still far, otherwise 0 mark
    final nextDelayMs =
        timeUntilOpenMs > tenMinutesMs ? (timeUntilOpenMs - tenMinutesMs) : timeUntilOpenMs;

    _boundaryTimer = Timer(Duration(milliseconds: nextDelayMs), () {
      if (!mounted) return;
      setState(() {});
      // After hitting 10-minute boundary, schedule again to hit 0; if we hit 0, the logic will early return
      _scheduleTenMinuteBoundaryRefresh();
    });
  }
  @override
  Widget build(BuildContext context) {
    // 检查是否是集合竞价状态
    if (!_isInListingPhase()) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _getListingTipTitle(),
                style: context.cvColors().textFirst.s14W600,
              ),
              const SizedBox(width: 8),
              if (_shouldShowCancelOrderButton()) _buildCancelOrderButton(context),
              if (_shouldShowNonCancellableTag()) _buildNonCancellableTag(context),
              const Spacer(),
              if (_shouldShowCountdown())
                MSXTradeTimeCountdownWidget.fromMilliseconds(
                  targetTimeMs: widget.currentSymbolConfig?.listingEndTime?.toInt() ?? 0,
                  onComplete: () {
                    // 倒计时完成时的回调
                    if (mounted) {
                      setState(() {});
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _getListingTipDescription(),
            style: context.cvColors().textThird.s12W400,
          ),
        ],
      ),
    );
  }

  /// 判断是否在集合竞价阶段
  bool _isInListingPhase() {
    final config = widget.currentSymbolConfig;

    if (config == null) return false;

    // 检查是否是集合竞价状态：state != online 且 isListing == 1
    if (config.isListing != 1) return false;
    if (config.state == MSXSpotMarketState.online) return false;

    // 在集合竞价阶段始终显示提示（包括等待开盘状态）
    return true;
  }

  /// 获取集合竞价提示标题
  String _getListingTipTitle() {
    final config = widget.currentSymbolConfig;
    final currentTime = widget.systemTime ?? DateTime.now().millisecondsSinceEpoch;

    if (config == null) return context.l10n().trade_listing_time;

    final listingEndTime = config.listingEndTime ?? 0;
    final timeUntilOpen = listingEndTime - currentTime;

    if (timeUntilOpen <= 0) {
      // 竞价结束等待开盘
      return context.l10n().trade_listing_wait_open;
    } else {
      // 集合竞价进行中
      return context.l10n().trade_listing_time;
    }
  }

  /// 获取集合竞价提示描述
  String _getListingTipDescription() {
    final config = widget.currentSymbolConfig;
    final currentTime = widget.systemTime ?? DateTime.now().millisecondsSinceEpoch;

    if (config == null) return '';

    final listingEndTime = config.listingEndTime ?? 0;
    final timeUntilOpen = listingEndTime - currentTime;

    return context.l10n().trade_listing_tips3;

    // // 距离结束时间超过10分钟(600000毫秒) - 可以自由撤单
    // if (timeUntilOpen > 600000) {
    //   return config.listingAllowCancel == 1 ? context.l10n().trade_listing_tips0 : context.l10n().trade_listing_tips1;
    // }
    // // 距离结束时间在10分钟之内且大于0 - 检查是否可以撤单
    // else if (timeUntilOpen > 0) {
    //   return config.listingAllowCancel == 1 ? context.l10n().trade_listing_tips0 : context.l10n().trade_listing_tips2;
    // }
    // // 竞价结束等待开盘 - 显示待开盘文案
    // else {
    //   return context.l10n().trade_listing_tips3;
    // }
  }

  /// 判断是否显示"Cancel Order"按钮
  bool _shouldShowCancelOrderButton() {
    final config = widget.currentSymbolConfig;
    final currentTime = widget.systemTime ?? DateTime.now().millisecondsSinceEpoch;

    if (config == null) return false;

    final listingEndTime = config.listingEndTime ?? 0;
    final timeUntilOpen = listingEndTime - currentTime;

    if (timeUntilOpen <= 0) {
      return false;
    }

    // 距离结束时间超过10分钟(600000毫秒) 且允许撤单时显示"Cancel Order"按钮
    return timeUntilOpen > 600000 || (config.listingAllowCancel == 1);
  }

  /// 判断是否显示"不可撤单"标签
  bool _shouldShowNonCancellableTag() {
    final config = widget.currentSymbolConfig;
    final currentTime = widget.systemTime ?? DateTime.now().millisecondsSinceEpoch;

    if (config == null) return false;

    final listingEndTime = config.listingEndTime ?? 0;
    final timeUntilOpen = listingEndTime - currentTime;

    // 剩余时间为10分钟之内(不超过600000毫秒)且allowCancel为false时显示"不可撤单"标签
    return timeUntilOpen > 0 && timeUntilOpen <= 600000 && (config.listingAllowCancel == 0);
  }

  /// 判断是否显示倒计时
  bool _shouldShowCountdown() {
    final config = widget.currentSymbolConfig;
    final currentTime = widget.systemTime ?? DateTime.now().millisecondsSinceEpoch;

    if (config == null) return false;

    final listingEndTime = config.listingEndTime ?? 0;
    final timeUntilOpen = listingEndTime - currentTime;

    // 只有在倒计时大于0时才显示倒计时
    return timeUntilOpen > 0;
  }

  /// 构建"Cancel Order"按钮
  Widget _buildCancelOrderButton(BuildContext context) {
    return GestureDetector(
      child: Container(
        height: 16,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().textWarning,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          context.l10n().trade_listing_cancel,
          style: context.cvColors().textWarning.s10W400.copyWith(
            color: context.cvColors().textWarning,
          ),
        ),
      ),
    );
  }

  /// 构建"Non-cancellable"标签
  Widget _buildNonCancellableTag(BuildContext context) {
    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border.all(
          color: context.cvColors().textWarning,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        context.l10n().trade_listing_no_cancel,
        style: context.cvColors().textWarning.s10W400.copyWith(
          color: context.cvColors().textWarning,
        ),
      ),
    );
  }
}

class MSXTradeTimeCountdownWidget extends StatefulWidget {
  const MSXTradeTimeCountdownWidget({
    super.key,
    required this.currentTime,
    required this.targetTime,
    this.onComplete,
    this.showDays = true,
  }) : _targetTimeMs = null;

  /// 便捷构造函数 - 使用毫秒时间戳
  const MSXTradeTimeCountdownWidget.fromMilliseconds({
    super.key,
    required int targetTimeMs,
    this.onComplete,
    this.showDays = true,
  })  : currentTime = null,
        targetTime = null,
        _targetTimeMs = targetTimeMs;

  /// 当前时间 (为null时使用DateTime.now())
  final DateTime? currentTime;

  /// 目标时间
  final DateTime? targetTime;

  final int? _targetTimeMs;

  /// 倒计时完成回调
  final VoidCallback? onComplete;

  /// 是否显示天数
  final bool showDays;

  @override
  State<MSXTradeTimeCountdownWidget> createState() =>
      MSX_JuTradeTimeCountdownWidgetState();
}

class MSX_JuTradeTimeCountdownWidgetState extends State<MSXTradeTimeCountdownWidget> {
  Timer? _timer;
  int _remainingSeconds = 0;
  StreamSubscription<MSXSystemTimeNotification>? _timeSubscription;

  @override
  void initState() {
    super.initState();
    _calculateRemainingTime();
    _startTimer();

    _timeSubscription =
        eventBus.on<MSXSystemTimeNotification>().listen((event) {
          if (mounted) {
            _cancelTimer();
            _calculateRemainingTimeFromEvent(event.currentTime);
            _startTimer();
          }
        });
  }

  @override
  void didUpdateWidget(MSXTradeTimeCountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentTime != widget.currentTime ||
        oldWidget.targetTime != widget.targetTime ||
        oldWidget._targetTimeMs != widget._targetTimeMs) {
      _calculateRemainingTime();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timeSubscription?.cancel();
    super.dispose();
  }

  /// 计算剩余时间
  void _calculateRemainingTime() {
    final now = widget.currentTime ?? DateTime.now();
    final target = widget.targetTime ??
        DateTime.fromMillisecondsSinceEpoch(widget._targetTimeMs ?? 0);

    final difference = target.difference(now);
    _remainingSeconds = difference.isNegative ? 0 : difference.inSeconds;
    if (mounted) {
      setState(() {});
    }
  }

  /// 根据系统时间事件计算剩余时间
  void _calculateRemainingTimeFromEvent(int currentTimeMs) {
    final target =
        widget.targetTime?.millisecondsSinceEpoch ?? widget._targetTimeMs ?? 0;
    final remainingMs = target - currentTimeMs;

    _remainingSeconds = remainingMs > 0 ? (remainingMs / 1000).round() : 0;
    if (mounted) {
      setState(() {});
    }
  }

  /// 启动计时器 (优化性能，减少资源占用)
  void _startTimer() {
    _cancelTimer();

    // 如果时间已经结束，直接调用完成回调
    if (_remainingSeconds <= 0) {
      widget.onComplete?.call();
      return;
    }

    // 每秒更新倒计时
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      _remainingSeconds--;

      if (_remainingSeconds <= 0) {
        _cancelTimer();
        widget.onComplete?.call();
        _remainingSeconds = 0; // 确保显示为0
      }

      if (mounted) {
        setState(() {});
      }
    });
  }

  /// 取消计时器
  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    // 如果倒计时结束，显示等待开盘
    if (_remainingSeconds <= 0) {
      return Container(
        alignment: Alignment.centerRight,
        child: Text(
          context.l10n().trade_listing_wait_open,
          style: context.cvColors().textFirst.s14W500,
        ),
      );
    }

    // 计算时间单位，即使为0也显示，保持布局稳定
    final days = _remainingSeconds ~/ 86400;
    final hours = (_remainingSeconds % 86400) ~/ 3600;
    final minutes = (_remainingSeconds % 3600) ~/ 60;
    final seconds = _remainingSeconds % 60;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 天数 (始终显示，保持布局稳定)
        if (widget.showDays) ...[
          _buildTimeUnit(context, days, suffix: 'D'),
          _buildSeparator(context),
        ],

        // 小时 (始终显示)
        _buildTimeUnit(context, hours),
        _buildSeparator(context),

        // 分钟 (始终显示)
        _buildTimeUnit(context, minutes),
        _buildSeparator(context),

        // 秒 (始终显示)
        _buildTimeUnit(context, seconds),
      ],
    );
  }

  /// 构建时间单位组件
  Widget _buildTimeUnit(BuildContext context, int value, {String? suffix}) {
    final displayText = suffix != null ? '$value$suffix' : value.toString().padLeft(2, '0');

    return Container(
      height: 20,
      padding: const EdgeInsets.fromLTRB(2.5, 0, 2.5, 0),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(
        child: Text(
          displayText,
          style: context.cvColors().textFirst.s12W500,
        ),
      ),
    );
  }

  /// 构建分隔符
  Widget _buildSeparator(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(':', style: context.cvColors().textDisable.s14W500),
    );
  }
}

