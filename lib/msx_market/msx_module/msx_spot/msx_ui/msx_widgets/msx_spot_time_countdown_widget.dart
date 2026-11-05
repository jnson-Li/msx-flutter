import 'dart:async';
import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_widget.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_common_tag.dart';

/// 现货时间倒计时 Widget

class MSXSpotTimeCountdownWidget extends StatefulWidget {
  const MSXSpotTimeCountdownWidget({
    super.key,
    required this.currentTime,
    required this.targetTime,
    this.onComplete,
    this.showDays = true,
  }) : _targetTimeMs = null;

  /// 便捷构造函数 - 使用毫秒时间戳
  const MSXSpotTimeCountdownWidget.fromMilliseconds({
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
  State<MSXSpotTimeCountdownWidget> createState() =>
      MSX_JuSpotTimeCountdownWidgetState();
}

class MSX_JuSpotTimeCountdownWidgetState extends State<MSXSpotTimeCountdownWidget> {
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
  void didUpdateWidget(MSXSpotTimeCountdownWidget oldWidget) {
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
    return MSXCommonTag(
        bgColor: context.cvColors().bgSecond,
        text: displayText,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        height: 20,
        minWidth: 20,
        radius: 2,
        style: context.cvColors().textFirst.s12W500,
    );
  }

  /// 构建分隔符
  Widget _buildSeparator(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(':', style: context.cvColors().textFirst.s14W500),
    );
  }
}
