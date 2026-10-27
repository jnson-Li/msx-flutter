import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 对应设计稿 Style
enum MSXCountdownStyle {
  /// 20 反色方块
  black,

  /// 20 卡片灰方块
  gray,

  /// 纯文本 12 medium
  text,

  /// 40 容器灰块
  largeGray,
}

/// 对应设计稿 Type / Time
enum MSXCountdownTime {
  /// HH/MM/SS
  hhmmss,

  /// DD/HH/MM/SS；天数为 0 时回退为时分秒
  ddhhmmss,
}

/// 对应设计稿 Type=Default / Group
enum MSXCountdownType {
  /// Default：时、分、秒各自一格
  unit,

  /// Group：时分秒收进同一胶囊
  group,
}

/// 由 remaining / Time 拆出的展示位，供渲染与单测共用
class MSXCountdownParts {
  const MSXCountdownParts({
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.showDay,
  });

  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final bool showDay;

  String get hourLabel => MSXCountdownVisual.twoDigits(hours);

  String get minuteLabel => MSXCountdownVisual.twoDigits(minutes);

  String get secondLabel => MSXCountdownVisual.twoDigits(seconds);

  String dayLabel(String suffix) => '$days$suffix';

  String clockLabel() => '$hourLabel:$minuteLabel:$secondLabel';

  String textLabel(String suffix) {
    if (showDay) {
      return '${dayLabel(suffix)} ${clockLabel()}';
    }
    return clockLabel();
  }
}

/// 间距、字号与默认剩余时间，对齐设计稿 Size / Spacing4
class MSXCountdownVisual {
  const MSXCountdownVisual({
    required this.height,
    required this.gap,
    required this.radius,
    required this.horizontalPadding,
    required this.fontSize,
    required this.semibold,
  });

  final double height;
  final double gap;
  final double radius;
  final double horizontalPadding;
  final double fontSize;
  final bool semibold;

  static const lineHeight = 1.3;
  static const unitSize = MSXUIConstants.px_20;
  static const largeHeight = MSXUIConstants.px_40;
  static const unitRadius = MSXUIConstants.radius2;
  static const largeRadius = MSXUIConstants.radius6;
  static const unitGap = MSXUIConstants.spacing4;
  static const largeGap = MSXUIConstants.spacing8;
  static const unitPadding = MSXUIConstants.px_2_5;
  static const dayPadding = MSXUIConstants.px_2;
  static const groupPadding = MSXUIConstants.spacing4;
  static const largePadding = MSXUIConstants.px_12;
  static const defaultDaySuffix = 'D';
  static const defaultRemaining = Duration(
    days: 3,
    hours: 3,
    minutes: 59,
    seconds: 23,
  );

  static String twoDigits(int value) {
    final safe = value < 0 ? 0 : value;
    return safe.toString().padLeft(2, '0');
  }

  static MSXCountdownVisual resolve({required MSXCountdownStyle style}) {
    if (style == MSXCountdownStyle.largeGray) {
      return const MSXCountdownVisual(
        height: largeHeight,
        gap: largeGap,
        radius: largeRadius,
        horizontalPadding: largePadding,
        fontSize: MSXUIConstants.textSize16,
        semibold: true,
      );
    }
    return const MSXCountdownVisual(
      height: unitSize,
      gap: unitGap,
      radius: unitRadius,
      horizontalPadding: unitPadding,
      fontSize: MSXUIConstants.textSize12,
      semibold: false,
    );
  }

  /// 天数为 0 时不展示天；时分秒始终补零完整展示
  static MSXCountdownParts parts({
    required Duration remaining,
    required MSXCountdownTime time,
  }) {
    final safe = remaining.isNegative ? Duration.zero : remaining;
    final days = safe.inDays;
    return MSXCountdownParts(
      days: days,
      hours: safe.inHours.remainder(24),
      minutes: safe.inMinutes.remainder(60),
      seconds: safe.inSeconds.remainder(60),
      showDay: time == MSXCountdownTime.ddhhmmss && days > 0,
    );
  }
}

/// 设计系统 Countdown，还原 Figma 倒计时
///
/// 默认 Style=Black、Time=HH/MM/SS、Type=Default。热区随内容 hug，
/// [autoTick] 为 true 时每秒刷新，页面销毁时释放 Timer。
class MSXCountdown extends StatefulWidget {
  const MSXCountdown({
    super.key,
    this.remaining,
    this.endTime,
    this.style = MSXCountdownStyle.black,
    this.time = MSXCountdownTime.hhmmss,
    this.type = MSXCountdownType.unit,
    this.daySuffix = MSXCountdownVisual.defaultDaySuffix,
    this.autoTick = true,
    this.onFinished,
  });

  /// 初始剩余；与 [endTime] 同时传入时以 endTime 为准
  final Duration? remaining;

  /// 目标结束时刻，按本地时钟计算剩余
  final DateTime? endTime;

  /// 对应 Style
  final MSXCountdownStyle style;

  /// 对应 Type=HH/MM/SS 或 DD/HH/MM/SS
  final MSXCountdownTime time;

  /// 对应 Type=Default / Group
  final MSXCountdownType type;

  /// 天数单位，设计稿默认 D
  final String daySuffix;

  /// 为 false 时不启动 Timer，供单测冻结画面
  final bool autoTick;

  /// 剩余到 0 时回调一次
  final VoidCallback? onFinished;

  static const rootKey = Key('msx_countdown');
  static const textKey = Key('msx_countdown_text');
  static const dayKey = Key('msx_countdown_day');
  static const hourKey = Key('msx_countdown_hour');
  static const minuteKey = Key('msx_countdown_minute');
  static const secondKey = Key('msx_countdown_second');
  static const groupKey = Key('msx_countdown_group');

  @override
  State<MSXCountdown> createState() => _MSXCountdownState();
}

class _MSXCountdownState extends State<MSXCountdown> {
  Timer? _timer;
  late Duration _remaining = _resolveRemaining();
  var _finished = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(MSXCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.remaining != widget.remaining ||
        oldWidget.endTime != widget.endTime ||
        oldWidget.autoTick != widget.autoTick) {
      _finished = false;
      _remaining = _resolveRemaining();
      _startTimer();
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  Duration _resolveRemaining() {
    final endTime = widget.endTime;
    if (endTime != null) {
      final diff = endTime.difference(DateTime.now());
      return diff.isNegative ? Duration.zero : diff;
    }
    return widget.remaining ?? MSXCountdownVisual.defaultRemaining;
  }

  void _startTimer() {
    _cancelTimer();
    if (!widget.autoTick || _remaining.inSeconds <= 0) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      final next = _resolveRemainingFromTick();
      setState(() => _remaining = next);
      if (next.inSeconds <= 0) {
        _cancelTimer();
        _notifyFinished();
      }
    });
  }

  Duration _resolveRemainingFromTick() {
    if (widget.endTime != null) {
      return _resolveRemaining();
    }
    final next = _remaining - const Duration(seconds: 1);
    return next.isNegative ? Duration.zero : next;
  }

  void _notifyFinished() {
    if (_finished) {
      return;
    }
    _finished = true;
    widget.onFinished?.call();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  bool get _useText => widget.style == MSXCountdownStyle.text;

  bool get _useGroup =>
      widget.type == MSXCountdownType.group &&
      widget.style != MSXCountdownStyle.text &&
      widget.style != MSXCountdownStyle.largeGray;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXCountdownVisual.resolve(style: widget.style);
    final parts = MSXCountdownVisual.parts(
      remaining: _remaining,
      time: widget.time,
    );
    final numberStyle = _numberStyle(colors, visual);
    final colonStyle = _colonStyle(colors, visual);

    Widget body;
    if (_useText) {
      body = Text(
        parts.textLabel(widget.daySuffix),
        key: MSXCountdown.textKey,
        style: numberStyle,
      );
    } else if (_useGroup) {
      body = _groupRow(colors, visual, parts, numberStyle, colonStyle);
    } else {
      body = _unitRow(colors, visual, parts, numberStyle, colonStyle);
    }

    return Row(
      key: MSXCountdown.rootKey,
      mainAxisSize: MainAxisSize.min,
      children: [body],
    );
  }

  /// Group：可选天数格 + 时分秒胶囊
  Widget _groupRow(
    MSXColors colors,
    MSXCountdownVisual visual,
    MSXCountdownParts parts,
    TextStyle numberStyle,
    TextStyle colonStyle,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (parts.showDay) ...[
          _box(
            key: MSXCountdown.dayKey,
            colors: colors,
            visual: visual,
            text: parts.dayLabel(widget.daySuffix),
            style: numberStyle,
            horizontalPadding: MSXCountdownVisual.groupPadding,
          ),
          SizedBox(width: visual.gap),
          Text(':', style: colonStyle),
          SizedBox(width: visual.gap),
        ],
        _box(
          key: MSXCountdown.groupKey,
          colors: colors,
          visual: visual,
          text: parts.clockLabel(),
          style: numberStyle,
          horizontalPadding: MSXCountdownVisual.groupPadding,
        ),
      ],
    );
  }

  /// Default：天 / 时 / 分 / 秒分格，冒号用三级色
  Widget _unitRow(
    MSXColors colors,
    MSXCountdownVisual visual,
    MSXCountdownParts parts,
    TextStyle numberStyle,
    TextStyle colonStyle,
  ) {
    final items = <Widget>[];
    if (parts.showDay) {
      items.add(
        _box(
          key: MSXCountdown.dayKey,
          colors: colors,
          visual: visual,
          text: parts.dayLabel(widget.daySuffix),
          style: numberStyle,
          horizontalPadding: visual.semibold
              ? visual.horizontalPadding
              : MSXCountdownVisual.dayPadding,
        ),
      );
    }
    items.addAll([
      _box(
        key: MSXCountdown.hourKey,
        colors: colors,
        visual: visual,
        text: parts.hourLabel,
        style: numberStyle,
        square: !visual.semibold,
      ),
      _box(
        key: MSXCountdown.minuteKey,
        colors: colors,
        visual: visual,
        text: parts.minuteLabel,
        style: numberStyle,
        square: !visual.semibold,
      ),
      _box(
        key: MSXCountdown.secondKey,
        colors: colors,
        visual: visual,
        text: parts.secondLabel,
        style: numberStyle,
        square: !visual.semibold,
      ),
    ]);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) ...[
            SizedBox(width: visual.gap),
            Text(':', style: colonStyle),
            SizedBox(width: visual.gap),
          ],
          items[i],
        ],
      ],
    );
  }

  Widget _box({
    required Key key,
    required MSXColors colors,
    required MSXCountdownVisual visual,
    required String text,
    required TextStyle style,
    double? horizontalPadding,
    bool square = false,
  }) {
    final padding = horizontalPadding ?? visual.horizontalPadding;
    return Container(
      key: key,
      width: square ? visual.height : null,
      height: visual.height,
      padding: EdgeInsets.symmetric(horizontal: square ? 0 : padding),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _unitColor(colors),
        borderRadius: BorderRadius.circular(visual.radius),
      ),
      child: Text(text, style: style),
    );
  }

  Color _unitColor(MSXColors colors) {
    switch (widget.style) {
      case MSXCountdownStyle.black:
        return colors.bgInversePrimary;
      case MSXCountdownStyle.gray:
        return colors.layerCard;
      case MSXCountdownStyle.largeGray:
        return colors.container;
      case MSXCountdownStyle.text:
        return Colors.transparent;
    }
  }

  TextStyle _numberStyle(MSXColors colors, MSXCountdownVisual visual) {
    final color = widget.style == MSXCountdownStyle.black
        ? colors.textInverseMain
        : colors.textFirst;
    final base = visual.semibold ? color.s16W600 : color.s12W500;
    return base.copyWith(height: MSXCountdownVisual.lineHeight);
  }

  TextStyle _colonStyle(MSXColors colors, MSXCountdownVisual visual) {
    final base =
        visual.semibold ? colors.textThird.s16W600 : colors.textThird.s12W500;
    return base.copyWith(height: MSXCountdownVisual.lineHeight);
  }
}
