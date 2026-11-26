import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 交易时段，决定标签文案与前缀图标
enum MSXMarketSession {
  /// 盘前
  preMarket,

  /// 盘中
  regular,

  /// 盘后
  afterHours,

  /// 休市。顶部标签不展示图标，闪电图标只出现在时段弹窗卡片。
  closed,

  /// 停牌，不展示图标。弹窗运行状态用「停牌中」。
  halted,

  /// 非交易时段，不展示图标。弹窗运行状态仍是「非交易时段」。
  nonTrading,
}

/// 一天中的一个交易时段，起止时间为距 UTC 0 点的偏移，结束时间不含
class MSXMarketSessionPeriod {
  const MSXMarketSessionPeriod({
    required this.session,
    required this.start,
    required this.end,
    this.liquidity = 0,
    this.startAt,
    this.endAt,
  });

  final MSXMarketSession session;

  /// 开始时间，如 Duration(hours: 9) 表示 09:00 UTC。绝对时段不使用这个值。
  final Duration start;

  /// 结束时间；小于等于开始时间时视为跨过 UTC 0 点。绝对时段不使用这个值。
  final Duration end;

  /// 流动性档位 0~4，对应流动性图形中实心条的数量
  final int liquidity;

  /// 绝对开始时间。有值时按时长比例画时间轴，不再折进 24 小时。
  final DateTime? startAt;

  /// 绝对结束时间，不含本时刻。
  final DateTime? endAt;

  bool get usesAbsoluteTime => startAt != null && endAt != null;

  /// 时段时长。绝对时段按真实起止计算，起止相同的日内时段视为整天。
  Duration get duration {
    final absoluteStart = startAt;
    final absoluteEnd = endAt;
    if (absoluteStart != null && absoluteEnd != null) {
      final value = absoluteEnd.difference(absoluteStart);
      return value <= Duration.zero ? Duration.zero : value;
    }
    final value = MSXMarketSessionSchedule.wrapDay(end - start);
    return value == Duration.zero ? MSXMarketSessionSchedule.day : value;
  }

  bool contains(Duration timeOfDay) => elapsedAt(timeOfDay) < duration;

  Duration elapsedAt(Duration timeOfDay) =>
      MSXMarketSessionSchedule.wrapDay(timeOfDay - start);

  Duration remainingAt(Duration timeOfDay) => duration - elapsedAt(timeOfDay);

  /// 从 [time] 到本段开始已经过了多久。绝对时段超过结束时间后停在段尾。
  Duration elapsedUntil(DateTime time) {
    if (usesAbsoluteTime) {
      final elapsed = time.toUtc().difference(startAt!.toUtc());
      if (elapsed.isNegative) {
        return Duration.zero;
      }
      if (elapsed > duration) {
        return duration;
      }
      return elapsed;
    }
    return elapsedAt(MSXMarketSessionSchedule.timeOfDay(time));
  }

  Duration remainingUntil(DateTime time) {
    final remaining = duration - elapsedUntil(time);
    return remaining.isNegative ? Duration.zero : remaining;
  }
}

/// 交易时段排期：按时间轴顺序首尾相接，覆盖 24 小时
class MSXMarketSessionSchedule {
  const MSXMarketSessionSchedule({
    required this.periods,
    this.daylightSaving = false,
  });

  /// 美股默认排期（UTC）：盘前 04:00、盘中 09:30、盘后 16:00、休市 20:00（美东时间），
  /// 冬令时美东 = UTC-5，夏令时美东 = UTC-4
  factory MSXMarketSessionSchedule.usStock({required bool daylightSaving}) {
    final offset = daylightSaving ? 4 : 5;
    Duration at(int hours, [int minutes = 0]) =>
        wrapDay(Duration(hours: hours + offset, minutes: minutes));
    return MSXMarketSessionSchedule(
      daylightSaving: daylightSaving,
      periods: [
        MSXMarketSessionPeriod(
          session: MSXMarketSession.preMarket,
          start: at(4),
          end: at(9, 30),
          liquidity: 3,
        ),
        MSXMarketSessionPeriod(
          session: MSXMarketSession.regular,
          start: at(9, 30),
          end: at(16),
          liquidity: 4,
        ),
        MSXMarketSessionPeriod(
          session: MSXMarketSession.afterHours,
          start: at(16),
          end: at(20),
          liquidity: 2,
        ),
        MSXMarketSessionPeriod(
          session: MSXMarketSession.closed,
          start: at(20),
          end: at(4),
        ),
      ],
    );
  }

  /// 按传入时刻自动判断美股冬令时 / 夏令时
  factory MSXMarketSessionSchedule.usStockAt(DateTime time) =>
      MSXMarketSessionSchedule.usStock(
        daylightSaving: isUsDaylightSaving(time),
      );

  final List<MSXMarketSessionPeriod> periods;

  /// 夏令时展示「夏令时」标签，否则展示「冬令时」
  final bool daylightSaving;

  static const day = Duration(days: 1);

  static Duration wrapDay(Duration value) =>
      Duration(microseconds: value.inMicroseconds % day.inMicroseconds);

  static Duration timeOfDay(DateTime time) {
    final utc = time.toUtc();
    return Duration(
      hours: utc.hour,
      minutes: utc.minute,
      seconds: utc.second,
      milliseconds: utc.millisecond,
      microseconds: utc.microsecond,
    );
  }

  /// 美国夏令时：3 月第二个周日 02:00 至 11 月第一个周日 02:00（美东当地时间）
  static bool isUsDaylightSaving(DateTime time) {
    final utc = time.toUtc();
    final start = DateTime.utc(utc.year, 3, _nthSunday(utc.year, 3, 2), 7);
    final end = DateTime.utc(utc.year, 11, _nthSunday(utc.year, 11, 1), 6);
    return !utc.isBefore(start) && utc.isBefore(end);
  }

  /// 任意时刻换成美东 HH:mm。夏令时 UTC-4，冬令时 UTC-5。
  /// 先转到 UTC 再减偏移，读出来的 hour/minute 就是美东钟面。
  static String easternClock(DateTime time) {
    final utc = time.toUtc();
    final offsetHours = isUsDaylightSaving(utc) ? 4 : 5;
    final eastern = utc.subtract(Duration(hours: offsetHours));
    final hour = eastern.hour.toString().padLeft(2, '0');
    final minute = eastern.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// 距离下一分钟的等待。美东偏移是整小时，分钟边界和设备时钟一致。
  static Duration easternClockRefreshDelay(DateTime time) {
    final remainder = time.millisecondsSinceEpoch % 60000;
    if (remainder <= 0) {
      return const Duration(minutes: 1);
    }
    return Duration(milliseconds: 60000 - remainder);
  }

  static int _nthSunday(int year, int month, int nth) {
    final first = DateTime.utc(year, month);
    final offset = (DateTime.sunday - first.weekday) % 7;
    return 1 + offset + (nth - 1) * 7;
  }

  /// 当前所处时段下标；排期未覆盖该时刻时返回 -1。
  /// 绝对时间的最后一段结束后仍返回最后一段，避免刷新回来之前弹窗变空。
  int indexAt(DateTime time) {
    if (periods.isNotEmpty && periods.first.usesAbsoluteTime) {
      final utc = time.toUtc();
      for (var i = 0; i < periods.length; i++) {
        final start = periods[i].startAt?.toUtc();
        final end = periods[i].endAt?.toUtc();
        if (start != null &&
            end != null &&
            !utc.isBefore(start) &&
            utc.isBefore(end)) {
          return i;
        }
      }
      final lastEnd = periods.last.endAt?.toUtc();
      if (lastEnd != null && !utc.isBefore(lastEnd)) {
        return periods.length - 1;
      }
      return -1;
    }
    final t = timeOfDay(time);
    for (var i = 0; i < periods.length; i++) {
      if (periods[i].contains(t)) {
        return i;
      }
    }
    return -1;
  }

  MSXMarketSessionPeriod? periodAt(DateTime time) {
    final index = indexAt(time);
    return index < 0 ? null : periods[index];
  }
}

/// 交易时段标签：灰底 16 高，前缀 12 图标 + 10 号文案
///
/// 时段由调用方根据行情状态换算后传入；传入 [schedule] 时点击弹出交易时间段弹窗。
class MSXMarketSessionTag extends StatelessWidget {
  const MSXMarketSessionTag({
    super.key,
    required this.session,
    this.schedule,
    this.clock,
    this.scheduleOf,
    this.currentIndexOf,
    this.statusOverrideOf,
    this.child,
  });

  final MSXMarketSession session;

  /// 弹窗使用的排期；为空且没有 [scheduleOf] 时标签不可点击
  final MSXMarketSessionSchedule? schedule;

  /// 弹窗计算当前时段的时钟，默认系统时间
  final DateTime Function()? clock;

  /// 弹窗每秒读取的最新排期。详情页刷新后，已打开的弹窗用这个回调换时间表。
  final MSXMarketSessionSchedule? Function()? scheduleOf;

  /// 时间轴当前段下标。返回 null 时按时钟在排期里查找。
  final int? Function()? currentIndexOf;

  /// 覆盖状态文案。停牌时标签保持非交易时段，倒计时隐藏。
  final MSXMarketSession? Function()? statusOverrideOf;

  /// 自定义可点击内容；未传入时显示标准时段标签。
  final Widget? child;

  static const rootKey = Key('msx_market_session_tag');
  static const iconKey = Key('msx_market_session_tag_icon');
  static const labelKey = Key('msx_market_session_tag_label');

  static const height = MSXUIConstants.px_16;
  static const iconSize = MSXUIConstants.px_12;
  static const lineHeight = 1.3;

  /// 顶部标签前缀图标。盘前与盘后共用太阳图标、靠颜色区分。
  /// 休市、停牌和非交易时段返回 null，顶部只显示文案。
  static String? iconAssetOf(MSXMarketSession session) {
    switch (session) {
      case MSXMarketSession.preMarket:
      case MSXMarketSession.afterHours:
        return ImagesIconAsset.assetSvgLightMode;
      case MSXMarketSession.regular:
        return ImagesIconAsset.assetSvgMarketSessionRegular;
      case MSXMarketSession.closed:
      case MSXMarketSession.halted:
      case MSXMarketSession.nonTrading:
        return null;
    }
  }

  /// 图标颜色：盘前品牌色、盘中成功绿、盘后警示橙、休市次级灰
  static Color? iconColorOf(MSXMarketSession session, MSXColors colors) {
    switch (session) {
      case MSXMarketSession.preMarket:
        return colors.textBrand;
      case MSXMarketSession.regular:
        return colors.textSuccess;
      case MSXMarketSession.afterHours:
        return colors.textWarning;
      case MSXMarketSession.closed:
        return colors.textSecond;
      case MSXMarketSession.halted:
      case MSXMarketSession.nonTrading:
        return null;
    }
  }

  static String labelOf(MSXMarketSession session, Lt l10n) {
    switch (session) {
      case MSXMarketSession.preMarket:
        return l10n.market_session_pre_market;
      case MSXMarketSession.regular:
        return l10n.market_session_regular;
      case MSXMarketSession.afterHours:
        return l10n.market_session_after_hours;
      case MSXMarketSession.closed:
        return l10n.market_session_closed;
      case MSXMarketSession.halted:
        return l10n.market_session_halted;
      case MSXMarketSession.nonTrading:
        return l10n.market_session_non_trading;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final asset = iconAssetOf(session);
    final iconColor = iconColorOf(session, colors);
    final schedule = this.schedule;
    final canOpen = schedule != null || scheduleOf != null;

    // 标准时段使用灰底标签；传入自定义内容时保留内容外观并复用同一点击弹窗。
    Widget chip = child ??
        _MSXSessionChip(
          label: labelOf(session, context.l10n()),
          labelKey: labelKey,
          icon: asset != null && iconColor != null
              ? SvgPicture.asset(
                  asset,
                  key: iconKey,
                  width: iconSize,
                  height: iconSize,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                )
              : null,
        );
    if (canOpen) {
      chip = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final current = scheduleOf?.call() ?? schedule;
          if (current == null) {
            return;
          }
          showMSXMarketSessionSheet(
            context,
            schedule: current,
            clock: clock,
            scheduleOf: scheduleOf,
            currentIndexOf: currentIndexOf,
            statusOverrideOf: statusOverrideOf,
          );
        },
        child: chip,
      );
    }

    // 宽度随内容收缩；父级空间不足时文案省略而不是溢出
    return Align(
      key: rootKey,
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: chip,
    );
  }
}

/// 灰底 16 高小标签：左右内边距 4、圆角 4，图标与文案间距 2
class _MSXSessionChip extends StatelessWidget {
  const _MSXSessionChip({
    super.key,
    required this.label,
    this.labelKey,
    this.icon,
  });

  final String label;
  final Key? labelKey;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      height: MSXMarketSessionTag.height,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_4),
      decoration: BoxDecoration(
        color: colors.bgGray,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            icon!,
            const SizedBox(width: MSXUIConstants.spacing2),
          ],
          Flexible(
            child: Text(
              label,
              key: labelKey,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: colors.textFirst.s10W400.copyWith(
                height: MSXMarketSessionTag.lineHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 从底部弹出交易时间段弹窗：拖拽条 + 标题，无关闭按钮与底部按钮
Future<void> showMSXMarketSessionSheet(
  BuildContext context, {
  required MSXMarketSessionSchedule schedule,
  String? title,
  String? description,
  DateTime Function()? clock,
  MSXMarketSessionSchedule? Function()? scheduleOf,
  int? Function()? currentIndexOf,
  MSXMarketSession? Function()? statusOverrideOf,
}) {
  return showMSXModal(
    context,
    showDragHandle: true,
    showClose: false,
    showFooter: false,
    title: title ?? context.l10n().market_session_sheet_title_us,
    child: MSXMarketSessionPanel(
      schedule: schedule,
      description: description,
      clock: clock,
      scheduleOf: scheduleOf,
      currentIndexOf: currentIndexOf,
      statusOverrideOf: statusOverrideOf,
    ),
  );
}

/// 交易时间段弹窗内容：说明、时间轴与倒计时、各时段流动性卡片
///
/// 当前时段由 [clock] 与 [schedule] 计算，时间轴上当前时段实色、其余半透明，
/// 倒计时每秒刷新。
class MSXMarketSessionPanel extends StatefulWidget {
  const MSXMarketSessionPanel({
    super.key,
    required this.schedule,
    this.description,
    this.clock,
    this.scheduleOf,
    this.currentIndexOf,
    this.statusOverrideOf,
  });

  final MSXMarketSessionSchedule schedule;

  /// 说明文案；为空时使用本地化的美股说明
  final String? description;

  /// 当前时间来源，默认系统时间
  final DateTime Function()? clock;

  /// 每秒刷新时读取的最新排期；为空时使用打开弹窗时的 [schedule]。
  final MSXMarketSessionSchedule? Function()? scheduleOf;

  /// 当前段下标。为空时按 [clock] 在排期中计算。
  final int? Function()? currentIndexOf;

  /// 非空时替换状态文案并隐藏倒计时，时间轴仍按时钟定位。
  final MSXMarketSession? Function()? statusOverrideOf;

  static const descriptionKey = Key('msx_market_session_panel_description');
  static const markerKey = Key('msx_market_session_panel_marker');
  static const statusKey = Key('msx_market_session_panel_status');
  static const daylightTagKey = Key('msx_market_session_panel_daylight');
  static const countdownKey = Key('msx_market_session_panel_countdown');

  static Key segmentKey(int index) =>
      ValueKey('msx_market_session_panel_segment_$index');

  static Key tickKey(int index) =>
      ValueKey('msx_market_session_panel_tick_$index');

  static Key periodKey(int index) =>
      ValueKey('msx_market_session_panel_period_$index');

  static Key liquidityBarKey(int period, int bar) =>
      ValueKey('msx_market_session_panel_liquidity_${period}_$bar');

  static const inactiveOpacity = 0.45;
  static const timelineHeight = MSXUIConstants.px_8;
  static const segmentHeight = MSXUIConstants.px_4;
  static const segmentGap = MSXUIConstants.spacing4;
  static const markerWidth = MSXUIConstants.px_3;
  static const liquidityBarCount = 4;
  static const lineHeight = 1.3;

  static String periodTitleOf(MSXMarketSession session, Lt l10n) {
    switch (session) {
      case MSXMarketSession.preMarket:
        return l10n.market_session_pre_market_trading;
      case MSXMarketSession.regular:
        return l10n.market_session_regular_trading;
      case MSXMarketSession.afterHours:
        return l10n.market_session_after_hours_trading;
      case MSXMarketSession.closed:
        return l10n.market_session_closed;
      case MSXMarketSession.halted:
        return l10n.market_session_halted;
      case MSXMarketSession.nonTrading:
        return l10n.market_session_non_trading;
    }
  }

  static String statusOf(MSXMarketSession session, Lt l10n) {
    switch (session) {
      case MSXMarketSession.preMarket:
        return l10n.market_session_status_pre_market;
      case MSXMarketSession.regular:
        return l10n.market_session_status_regular;
      case MSXMarketSession.afterHours:
        return l10n.market_session_status_after_hours;
      case MSXMarketSession.closed:
        return l10n.market_session_status_closed;
      case MSXMarketSession.halted:
        return l10n.market_session_status_halted;
      case MSXMarketSession.nonTrading:
        return l10n.market_session_non_trading;
    }
  }

  /// 按下一个时段选择倒计时文案，如「1d 22h:15m:40s 后盘前」
  static String countdownOf(
    MSXMarketSession next,
    Duration remaining,
    Lt l10n,
  ) {
    final String template;
    switch (next) {
      case MSXMarketSession.preMarket:
        template = l10n.market_session_countdown_pre_market;
        break;
      case MSXMarketSession.regular:
        template = l10n.market_session_countdown_regular;
        break;
      case MSXMarketSession.afterHours:
        template = l10n.market_session_countdown_after_hours;
        break;
      case MSXMarketSession.closed:
      case MSXMarketSession.halted:
      case MSXMarketSession.nonTrading:
        template = l10n.market_session_countdown_closed;
        break;
    }
    return template.format([formatCountdown(remaining)]);
  }

  /// 流动性档位：0~1 低、2~3 中等、4 高
  static String liquidityLabelOf(int level, Lt l10n) {
    if (level >= liquidityBarCount) {
      return l10n.market_session_liquidity_high;
    }
    if (level >= 2) {
      return l10n.market_session_liquidity_medium;
    }
    return l10n.on_chain_risk_liquidity_short;
  }

  /// 不足一天只显示时分秒；满 24 小时后把整天拆出来，如「1d 22h:15m:40s」。
  /// 周内休市约 8 小时。周末或节假日更长时，时间轴仍按 8 小时绘制，避免挤没前面的刻度。
  static const closedAxisCap = Duration(hours: 8);

  /// 时间轴使用的视觉时长。卡片时间和倒计时仍用真实时长。
  static Duration axisDurationOf(MSXMarketSessionPeriod period) {
    final duration = period.duration;
    if (period.session != MSXMarketSession.closed ||
        duration <= closedAxisCap) {
      return duration;
    }
    return closedAxisCap;
  }

  static String formatCountdown(Duration value) {
    final safe = value.isNegative ? Duration.zero : value;
    String two(int n) => n.toString().padLeft(2, '0');
    final clock = '${two(safe.inHours % 24)}h:${two(safe.inMinutes % 60)}m:'
        '${two(safe.inSeconds % 60)}s';
    final days = safe.inDays;
    if (days <= 0) {
      return clock;
    }
    return '${days}d $clock';
  }

  static String formatClock(Duration offset, {bool withSeconds = false}) {
    final value = MSXMarketSessionSchedule.wrapDay(offset);
    String two(int n) => n.toString().padLeft(2, '0');
    final text = '${two(value.inHours)}:${two(value.inMinutes % 60)}';
    return withSeconds ? '$text:${two(value.inSeconds % 60)}' : text;
  }

  /// 绝对时间戳按美东时刻展示，冬夏令时用美股切换规则。
  static String formatEastern(DateTime time, {bool withSeconds = false}) {
    final utc = time.toUtc();
    final offset = MSXMarketSessionSchedule.isUsDaylightSaving(utc) ? 4 : 5;
    final eastern = utc.subtract(Duration(hours: offset));
    String two(int n) => n.toString().padLeft(2, '0');
    final text = '${two(eastern.hour)}:${two(eastern.minute)}';
    return withSeconds ? '$text:${two(eastern.second)}' : text;
  }

  static String boundaryOf(MSXMarketSessionPeriod period, {required bool end}) {
    if (period.usesAbsoluteTime) {
      final time = end ? period.endAt! : period.startAt!;
      return formatEastern(time);
    }
    return formatClock(end ? period.end : period.start);
  }

  /// 卡片时间区间。绝对时段用美东时间，结束时刻取不含边界的前一秒。
  static String rangeOf(MSXMarketSessionPeriod period, {String? zone}) {
    if (period.usesAbsoluteTime) {
      final end = period.endAt!.toUtc().subtract(const Duration(seconds: 1));
      final text = '${formatEastern(period.startAt!)} – '
          '${formatEastern(end, withSeconds: true)}';
      if (zone == null || zone.isEmpty) {
        return text;
      }
      return '$text $zone';
    }
    final end = formatClock(
      period.end - const Duration(seconds: 1),
      withSeconds: true,
    );
    return '${formatClock(period.start)} – $end UTC';
  }

  @override
  State<MSXMarketSessionPanel> createState() => _MSXMarketSessionPanelState();
}

class _MSXMarketSessionPanelState extends State<MSXMarketSessionPanel> {
  Timer? _ticker;

  MSXMarketSessionSchedule get _schedule =>
      widget.scheduleOf?.call() ?? widget.schedule;

  @override
  void initState() {
    super.initState();
    // 倒计时与时间游标每秒刷新，弹窗关闭时在 dispose 中取消
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final schedule = _schedule;
    final now = (widget.clock ?? DateTime.now)();
    final overrideIndex = widget.currentIndexOf?.call();
    var current = overrideIndex ?? schedule.indexAt(now);
    if (current >= schedule.periods.length) {
      current = schedule.periods.isEmpty ? -1 : schedule.periods.length - 1;
    }

    // 内容区左右 16、上 8 下 16：说明 → 时间轴 → 时段卡片，区块间距 16、卡片间距 12
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing8,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.description ?? l10n.market_session_sheet_desc_us,
            key: MSXMarketSessionPanel.descriptionKey,
            style: colors.textSecond.s14W400.copyWith(
              height: MSXMarketSessionPanel.lineHeight,
            ),
          ),
          if (schedule.periods.isNotEmpty) ...[
            const SizedBox(height: MSXUIConstants.spacing16),
            _timeline(colors, l10n, now, current),
            const SizedBox(height: MSXUIConstants.spacing16),
            for (var i = 0; i < schedule.periods.length; i++) ...[
              if (i > 0) const SizedBox(height: MSXUIConstants.spacing12),
              _periodCard(i, colors, l10n),
            ],
          ],
        ],
      ),
    );
  }

  /// 时间轴按时长分段。休市超过一夜时按 8 小时绘制，刻度居中于分段交界，首尾贴边。
  Widget _timeline(MSXColors colors, Lt l10n, DateTime now, int current) {
    final periods = _schedule.periods;
    final tickStyle = colors.textSecond.s10W400.copyWith(
      height: MSXMarketSessionPanel.lineHeight,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gaps = MSXMarketSessionPanel.segmentGap * (periods.length - 1);
        final available = (width - gaps).clamp(0.0, double.infinity);
        final totalMicros = periods.fold<int>(
          0,
          (sum, period) =>
              sum +
              MSXMarketSessionPanel.axisDurationOf(period).inMicroseconds,
        );
        final widths = [
          for (final period in periods)
            available *
                MSXMarketSessionPanel.axisDurationOf(period).inMicroseconds /
                totalMicros,
        ];
        final starts = <double>[];
        var cursor = 0.0;
        for (final segment in widths) {
          starts.add(cursor);
          cursor += segment + MSXMarketSessionPanel.segmentGap;
        }

        // 游标落在当前时段内按已过时长等比的位置，并限制在时间轴范围内
        double? markerLeft;
        if (current >= 0) {
          final period = periods[current];
          final total = period.duration.inMicroseconds;
          final progress = total == 0
              ? 0.0
              : period.elapsedUntil(now).inMicroseconds / total;
          final center = starts[current] + widths[current] * progress;
          markerLeft = (center - MSXMarketSessionPanel.markerWidth / 2).clamp(
            0.0,
            (width - MSXMarketSessionPanel.markerWidth)
                .clamp(0.0, double.infinity),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: MSXMarketSessionPanel.timelineHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Row(
                      children: [
                        for (var i = 0; i < periods.length; i++) ...[
                          if (i > 0)
                            const SizedBox(
                              width: MSXMarketSessionPanel.segmentGap,
                            ),
                          Container(
                            key: MSXMarketSessionPanel.segmentKey(i),
                            width: widths[i],
                            height: MSXMarketSessionPanel.segmentHeight,
                            color: _segmentColor(periods[i], colors).withValues(
                              alpha: i == current
                                  ? 1
                                  : MSXMarketSessionPanel.inactiveOpacity,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (markerLeft != null)
                    Positioned(
                      left: markerLeft,
                      top: 0,
                      child: Container(
                        key: MSXMarketSessionPanel.markerKey,
                        width: MSXMarketSessionPanel.markerWidth,
                        height: MSXMarketSessionPanel.timelineHeight,
                        color: colors.textFirst,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: MSXUIConstants.spacing8),
            SizedBox(
              height: 10 * MSXMarketSessionPanel.lineHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Text(
                      MSXMarketSessionPanel.boundaryOf(periods.first, end: false),
                      key: MSXMarketSessionPanel.tickKey(0),
                      style: tickStyle,
                    ),
                  ),
                  for (var i = 1; i < periods.length; i++)
                    Positioned(
                      left: starts[i] - MSXMarketSessionPanel.segmentGap / 2,
                      top: 0,
                      child: FractionalTranslation(
                        translation: const Offset(-0.5, 0),
                        child: Text(
                          MSXMarketSessionPanel.boundaryOf(periods[i], end: false),
                          key: MSXMarketSessionPanel.tickKey(i),
                          style: tickStyle,
                        ),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Text(
                      MSXMarketSessionPanel.boundaryOf(periods.last, end: true),
                      key: MSXMarketSessionPanel.tickKey(periods.length),
                      style: tickStyle,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: MSXUIConstants.spacing8),
            _statusRow(colors, l10n, now, current, width),
          ],
        );
      },
    );
  }

  /// 左侧当前状态 + 冬/夏令时标签，右侧距下一时段的倒计时；
  /// 倒计时最多占 60% 宽度，长译文时两侧均省略而不溢出
  Widget _statusRow(
    MSXColors colors,
    Lt l10n,
    DateTime now,
    int current,
    double width,
  ) {
    final periods = _schedule.periods;
    final statusOverride = widget.statusOverrideOf?.call();
    String? countdown;
    String status = '';
    MSXMarketSession? statusSession;
    if (statusOverride != null) {
      statusSession = statusOverride;
      status = MSXMarketSessionPanel.statusOf(statusOverride, l10n);
    } else if (current >= 0 && current < periods.length) {
      final period = periods[current];
      final next = periods[(current + 1) % periods.length];
      statusSession = period.session;
      status = MSXMarketSessionPanel.statusOf(period.session, l10n);
      countdown = MSXMarketSessionPanel.countdownOf(
        next.session,
        period.remainingUntil(now),
        l10n,
      );
    }
    final dotColor = statusSession == null
        ? null
        : MSXMarketSessionTag.iconColorOf(statusSession, colors) ??
            colors.textSecond;
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              if (status.isNotEmpty) ...[
                if (dotColor != null) ...[
                  Container(
                    width: MSXUIConstants.spacing4,
                    height: MSXUIConstants.spacing4,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: MSXUIConstants.spacing4),
                ],
                Flexible(
                  child: Text(
                    status,
                    key: MSXMarketSessionPanel.statusKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textSecond.s12W400.copyWith(
                      height: MSXMarketSessionPanel.lineHeight,
                    ),
                  ),
                ),
                const SizedBox(width: MSXUIConstants.spacing8),
              ],
              Flexible(
                child: _MSXSessionChip(
                  key: MSXMarketSessionPanel.daylightTagKey,
                  label: _schedule.daylightSaving
                      ? l10n.market_session_summer_time
                      : l10n.market_session_winter_time,
                ),
              ),
            ],
          ),
        ),
        if (countdown != null) ...[
          const SizedBox(width: MSXUIConstants.spacing8),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * 0.6),
            child: Text(
              countdown,
              key: MSXMarketSessionPanel.countdownKey,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: colors.textFirst.s12W400.copyWith(
                height: MSXMarketSessionPanel.lineHeight,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 时段卡片：左侧时段图标和美东时间，右侧流动性。休市额外说明周末和节假日，不画流动性条。
  Widget _periodCard(int index, MSXColors colors, Lt l10n) {
    final period = _schedule.periods[index];
    final color = _segmentColor(period, colors);
    // 休市顶部标签没有图标。闪电图标只放在弹窗休市卡片，其他时段仍用顶部同款图标。
    final asset = period.session == MSXMarketSession.closed
        ? ImagesIconAsset.assetSvgFileFlash
        : MSXMarketSessionTag.iconAssetOf(period.session);
    // 弹窗卡片图标：盘中 20，其余时段 16。圆形底仍是 40。
    final iconSize = period.session == MSXMarketSession.regular
        ? MSXUIConstants.px_20
        : MSXUIConstants.px_16;
    final level = period.liquidity
        .clamp(0, MSXMarketSessionPanel.liquidityBarCount)
        .toInt();
    final isClosed = period.session == MSXMarketSession.closed;
    final zone = period.usesAbsoluteTime ? l10n.stock_quote_us_eastern_time : null;
    final range = MSXMarketSessionPanel.rangeOf(period, zone: zone);
    final rangeText =
        isClosed ? l10n.market_session_closed_daily.format([range]) : range;
    return Container(
      key: MSXMarketSessionPanel.periodKey(index),
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing12,
        vertical: 20,
      ),
      decoration: BoxDecoration(
        color: colors.bgSecond,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
      ),
      child: Row(
        children: [
          if (asset != null) ...[
            Container(
              width: MSXUIConstants.px_40,
              height: MSXUIConstants.px_40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.bgFirst,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                asset,
                width: iconSize,
                height: iconSize,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
            ),
            const SizedBox(width: MSXUIConstants.spacing8),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MSXMarketSessionPanel.periodTitleOf(period.session, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: colors.textFirst.s14W600.copyWith(
                    height: MSXMarketSessionPanel.lineHeight,
                  ),
                ),
                const SizedBox(height: MSXUIConstants.spacing2),
                Text(
                  rangeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: colors.textSecond.s12W400.copyWith(
                    height: MSXMarketSessionPanel.lineHeight,
                  ),
                ),
                if (isClosed) ...[
                  const SizedBox(height: MSXUIConstants.spacing2),
                  Text(
                    l10n.market_session_closed_holiday,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textSecond.s12W400.copyWith(
                      height: MSXMarketSessionPanel.lineHeight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing12),
          Text(
            isClosed ? '--' : MSXMarketSessionPanel.liquidityLabelOf(level, l10n),
            maxLines: 1,
            softWrap: false,
            style: colors.textSecond.s10W400.copyWith(
              height: MSXMarketSessionPanel.lineHeight,
            ),
          ),
          if (!isClosed) ...[
            const SizedBox(width: MSXUIConstants.spacing8),
            for (var bar = 0; bar < MSXMarketSessionPanel.liquidityBarCount; bar++)
              Padding(
                padding: EdgeInsets.only(
                  left: bar == 0 ? 0 : MSXUIConstants.spacing4,
                ),
                child: Container(
                  key: MSXMarketSessionPanel.liquidityBarKey(index, bar),
                  width: MSXUIConstants.px_2,
                  height: MSXUIConstants.px_10,
                  decoration: bar < level
                      ? BoxDecoration(color: color)
                      : BoxDecoration(
                          border: Border.all(color: color, width: 0.5),
                        ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Color _segmentColor(MSXMarketSessionPeriod period, MSXColors colors) {
    return MSXMarketSessionTag.iconColorOf(period.session, colors) ??
        colors.textSecond;
  }
}
