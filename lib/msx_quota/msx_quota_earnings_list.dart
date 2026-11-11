import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_earnings_phone_calendar.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

/// 范围和发布时间两枚胶囊。打开时箭头朝上，点选后回调新的筛选。
class MSXQuotaEarningsFilterBar extends StatefulWidget {
  const MSXQuotaEarningsFilterBar({
    super.key,
    required this.scope,
    required this.release,
    required this.onChanged,
    this.showScope = true,
    this.showRelease = true,
    this.scopeKey = MSXQuotaEarningsFilterBar.defaultScopeKey,
    this.releaseKey = MSXQuotaEarningsFilterBar.defaultReleaseKey,
  });

  static const defaultScopeKey = Key('msx_quota_earnings_scope');
  static const defaultReleaseKey = Key('msx_quota_earnings_release');

  final MSXQuotaEarningsScope scope;
  final MSXQuotaEarningsRelease release;

  /// 未登录不展示范围。自选和持仓依赖登录态。
  final bool showScope;

  /// 未登录不展示发布时间，请求 session 固定 ALL。
  final bool showRelease;
  final void Function(
    MSXQuotaEarningsScope scope,
    MSXQuotaEarningsRelease release,
  ) onChanged;
  final Key scopeKey;
  final Key releaseKey;

  @override
  State<MSXQuotaEarningsFilterBar> createState() =>
      _MSXQuotaEarningsFilterBarState();
}

enum _EarningsFilterKind { scope, release }

class _MSXQuotaEarningsFilterBarState extends State<MSXQuotaEarningsFilterBar> {
  _EarningsFilterKind? _opening;

  /// 打开单选面板。当前项打勾，点选后收起并记住；点关闭则保持原选择。
  Future<void> _open(_EarningsFilterKind kind) async {
    if (_opening != null) {
      return;
    }
    setState(() => _opening = kind);
    final l10n = context.l10n();
    try {
      await showMSXPopupFilter(
        context,
        title: kind == _EarningsFilterKind.scope
            ? l10n.quota_earnings_scope
            : l10n.quota_earnings_publish_time,
        selectedId: kind == _EarningsFilterKind.scope
            ? widget.scope.name
            : widget.release.name,
        items: _items(kind, l10n),
        onSelected: (id) {
          if (kind == _EarningsFilterKind.scope) {
            widget.onChanged(
                MSXQuotaEarningsScope.values.byName(id), widget.release);
          } else {
            widget.onChanged(
                widget.scope, MSXQuotaEarningsRelease.values.byName(id));
          }
          Navigator.of(context).pop();
        },
      );
    } finally {
      if (mounted) {
        setState(() => _opening = null);
      }
    }
  }

  bool get _hasFilter =>
      (widget.showScope && widget.scope != MSXQuotaEarningsScope.all) ||
      (widget.showRelease && widget.release != MSXQuotaEarningsRelease.all);

  List<MSXPopupFilterItem> _items(_EarningsFilterKind kind, Lt l10n) {
    if (kind == _EarningsFilterKind.scope) {
      return [
        for (final item in MSXQuotaEarningsScope.values)
          MSXPopupFilterItem(id: item.name, label: item.label(l10n)),
      ];
    }
    return [
      for (final item in MSXQuotaEarningsRelease.values)
        MSXPopupFilterItem(id: item.name, label: item.label(l10n)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showScope && !widget.showRelease) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n();
    // 筛选行：高 44、左右 16。短文案按内容撑开，过长时省略，清除始终贴在右侧。
    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing16,
        ),
        child: MSXQuotaEarningsFilterRow(
          trailing: _hasFilter
              ? MSXQuotaEarningsClearButton(
                  onPressed: () => widget.onChanged(
                    MSXQuotaEarningsScope.all,
                    MSXQuotaEarningsRelease.all,
                  ),
                )
              : null,
          chips: [
            if (widget.showScope)
              MSXQuotaEarningsFilterChip(
                key: widget.scopeKey,
                label: widget.scope.chipLabel(l10n),
                expanded: _opening == _EarningsFilterKind.scope,
                onTap: () => _open(_EarningsFilterKind.scope),
              ),
            if (widget.showRelease)
              MSXQuotaEarningsFilterChip(
                key: widget.releaseKey,
                label: widget.release.chipLabel(l10n),
                expanded: _opening == _EarningsFilterKind.release,
                onTap: () => _open(_EarningsFilterKind.release),
              ),
          ],
        ),
      ),
    );
  }
}

/// 筛选行右侧的清除。12 Regular，品牌色。任一筛选项不是全部时才出现。
class MSXQuotaEarningsClearButton extends StatelessWidget {
  const MSXQuotaEarningsClearButton({super.key, required this.onPressed});

  static const buttonKey = Key('msx_quota_earnings_clear');

  final VoidCallback onPressed;

  static TextStyle textStyle(Color color) {
    return TextStyle(
      color: color,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.3,
      letterSpacing: 0,
      fontFamily: 'Switzer',
      fontFamilyFallback: const ['PingFang SC', 'Roboto'],
    );
  }

  /// 和按钮实际占位同一套字号，供筛选行判断是否还放得下。
  static double preferredWidth(BuildContext context) {
    return _quotaFilterTextWidth(
      context,
      context.l10n().quota_earnings_clear,
      textStyle(context.cvColors().textBrand),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: buttonKey,
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Text(
        context.l10n().quota_earnings_clear,
        maxLines: 1,
        softWrap: false,
        style: textStyle(context.cvColors().textBrand),
      ),
    );
  }
}

/// 筛选胶囊和右侧清除排成一行。
/// 宽度够时胶囊按文案撑开，清除贴在最右。不够时从更长的胶囊扣宽度并省略，短文案尽量保持完整。
class MSXQuotaEarningsFilterRow extends StatelessWidget {
  const MSXQuotaEarningsFilterRow({
    super.key,
    required this.chips,
    this.trailing,
  });

  final List<MSXQuotaEarningsFilterChip> chips;
  final Widget? trailing;

  static const double _gap = MSXUIConstants.spacing8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final preferred = [
          for (final chip in chips)
            MSXQuotaEarningsFilterChip.preferredWidth(context, chip.label),
        ];
        final betweenGaps = chips.length <= 1 ? 0.0 : (chips.length - 1) * _gap;
        final trailingWidth =
            trailing == null ? 0.0 : MSXQuotaEarningsClearButton.preferredWidth(context);
        final trailingGap = trailing == null ? 0.0 : _gap;
        // 留 1px，避免文字测量和实际排版的亚像素差再把行撑出屏幕。
        final budget = math.max(
          0.0,
          constraints.maxWidth - trailingWidth - betweenGaps - trailingGap - 1,
        );
        final widths = _quotaFilterFitWidths(preferred, budget);
        return Row(
          children: [
            for (var index = 0; index < chips.length; index++) ...[
              if (index > 0) const SizedBox(width: _gap),
              SizedBox(width: widths[index], child: chips[index]),
            ],
            if (trailing != null) ...[
              const Spacer(),
              trailing!,
            ],
          ],
        );
      },
    );
  }
}

/// 按内容宽度分配。超出预算时先压缩更宽的胶囊，且不低于箭头和内边距。
List<double> _quotaFilterFitWidths(List<double> preferred, double budget) {
  if (preferred.isEmpty) {
    return const [];
  }
  final total = preferred.fold<double>(0, (sum, width) => sum + width);
  if (total <= budget) {
    return preferred;
  }
  final widths = [...preferred];
  var overflow = total - budget;
  final order = List<int>.generate(widths.length, (index) => index)
    ..sort((a, b) => widths[b].compareTo(widths[a]));
  for (final index in order) {
    if (overflow <= 0) {
      break;
    }
    final shrinkable =
        math.max(0.0, widths[index] - MSXQuotaEarningsFilterChip.minWidth);
    final shrink = math.min(shrinkable, overflow);
    widths[index] -= shrink;
    overflow -= shrink;
  }
  return widths;
}

double _quotaFilterTextWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return painter.width.ceilToDouble();
}

/// 28 高筛选胶囊：输入底、6 圆角、14 Medium。箭头是 16 的实心三角，展开时旋转 180 度。
class MSXQuotaEarningsFilterChip extends StatelessWidget {
  const MSXQuotaEarningsFilterChip({
    super.key,
    required this.label,
    required this.expanded,
    required this.onTap,
  });

  static const _arrow = 'assets/images/icon/dropdown_arrow_down.svg';

  /// 左右 12 内边距、文案和箭头间距 8、箭头 16。再窄箭头会被挤出胶囊。
  static const double minWidth = MSXUIConstants.spacing12 * 2 +
      MSXUIConstants.spacing8 +
      MSXUIConstants.spacing16;

  final String label;
  final bool expanded;
  final VoidCallback onTap;

  static TextStyle labelStyle(Color color) {
    return color.s14W500.copyWith(height: 1.3);
  }

  /// 文案加胶囊内边距和箭头，和实际胶囊宽度一致。
  static double preferredWidth(BuildContext context, String label) {
    return _quotaFilterTextWidth(
          context,
          label,
          labelStyle(context.cvColors().textFirst),
        ) +
        minWidth;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: MSXUIConstants.px_28,
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing12,
        ),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: labelStyle(colors.textFirst),
              ),
            ),
            const SizedBox(width: MSXUIConstants.spacing8),
            RotatedBox(
              quarterTurns: expanded ? 2 : 0,
              child: SvgPicture.asset(
                _arrow,
                width: MSXUIConstants.spacing16,
                height: MSXUIConstants.spacing16,
                colorFilter: ColorFilter.mode(
                  colors.textFirst,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 当日无数据或加载失败。容器分别高 240、260，上下 40，内容垂直居中。
class MSXQuotaEarningsListFeedback extends StatelessWidget {
  const MSXQuotaEarningsListFeedback({
    super.key,
    required this.failed,
    this.onRetry,
  });

  static const emptyKey = Key('msx_quota_earnings_empty');
  static const failedKey = Key('msx_quota_earnings_failed');

  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return Padding(
      padding: const EdgeInsets.only(top: MSXUIConstants.spacing16),
      child: SizedBox(
        key: failed ? failedKey : emptyKey,
        height: failed ? 260 : 240,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(
            child: failed
                ? MSXEmpty(
                    type: MSXEmptyType.network,
                    size: MSXEmptySize.small,
                    title: l10n.quota_data_load_failed,
                    description: l10n.quota_check_network_retry,
                    buttonLabel: l10n.auth_retry,
                    onButtonTap: onRetry,
                  )
                : MSXEmpty(
                    type: MSXEmptyType.search,
                    size: MSXEmptySize.small,
                    showButton: false,
                    title: l10n.quota_earnings_empty_title,
                    description: l10n.quota_earnings_empty_desc,
                  ),
          ),
        ),
      ),
    );
  }
}

/// 筛选下方的日期星期。当日无数据也显示，加载失败时由页面收起。
class MSXQuotaEarningsDayHeader extends StatelessWidget {
  const MSXQuotaEarningsDayHeader({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final weekday = weekdayText(context, weekday: day.weekday) ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
        0,
      ),
      child: Text(
        msxQuotaEarningsDayLabel(day, weekday),
        key: MSXQuotaEarningsDayList.dayKey,
        style: colors.textFirst.s16W500.copyWith(
          height: 1.3,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

/// 三行财报占位。每一行单独扫光，参数与美股行情列表骨架相同。
class MSXQuotaEarningsSkeleton extends StatelessWidget {
  const MSXQuotaEarningsSkeleton({super.key});

  static const skeletonKey = Key('msx_quota_earnings_skeleton');
  static const _barWidths = <double>[180, 220, 80];

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final bone = colors.divideSecondLine;
    return Padding(
      key: skeletonKey,
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing16,
      ),
      child: Column(
        children: [
          // 每行单独包一层骨架，扫光按这一行的宽度走过，和行情列表逐行闪烁一致。
          for (var index = 0; index < 3; index++)
            Skeletonizer(
              enabled: true,
              effect: ShimmerEffect(
                baseColor: bone.withValues(alpha: 0.3),
                highlightColor: bone.withValues(alpha: 0.1),
                duration: const Duration(milliseconds: 1200),
              ),
              child: SizedBox(
                height: 94,
                child: Row(
                  children: [
                    Skeleton.leaf(
                      child: Container(
                        width: MSXUIConstants.px_32,
                        height: MSXUIConstants.px_32,
                        decoration: BoxDecoration(
                          color: bone,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: MSXUIConstants.spacing12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var bar = 0; bar < _barWidths.length; bar++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: bar == _barWidths.length - 1
                                  ? 0
                                  : MSXUIConstants.spacing8,
                            ),
                            child: Skeleton.leaf(
                              child: Container(
                                height: MSXUIConstants.px_12,
                                width: _barWidths[bar],
                                decoration: BoxDecoration(
                                  color: bone,
                                  borderRadius: BorderRadius.circular(
                                    MSXUIConstants.radius4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 选中日的财报卡片。超过上限时底部放查看更多，总数是筛选后的全部条数。
class MSXQuotaEarningsDayList extends StatelessWidget {
  const MSXQuotaEarningsDayList({
    super.key,
    required this.day,
    required this.events,
    required this.scope,
    required this.release,
    this.limit,
    this.onViewMore,
    this.addToCalendar,
    this.serverFiltered = false,
    this.showDayLabel = true,
  });

  static const viewMoreKey = Key('msx_quota_earnings_view_more');
  static const dayKey = Key('msx_quota_earnings_day');

  static Key eventKey(String symbol) => Key('msx_quota_earnings_event_$symbol');

  static Key calendarAddKey(String symbol) =>
      Key('msx_quota_earnings_calendar_$symbol');

  final DateTime day;
  final List<MSXQuotaEarningsEvent> events;
  final MSXQuotaEarningsScope scope;
  final MSXQuotaEarningsRelease release;

  /// 为空时展示筛选后的全部。日历页传 5。
  final int? limit;
  final VoidCallback? onViewMore;

  /// 为空时打开系统日历编辑页。测试可换成记录草稿的实现。
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  /// 接口已经按范围和时段过滤时，页面只做条数截断。
  final bool serverFiltered;

  /// 页面已经把日期放在筛选下方时，列表里不再重复。
  final bool showDayLabel;

  @override
  Widget build(BuildContext context) {
    final slice = msxQuotaEarningsSlice(
      events: events,
      scope: serverFiltered ? MSXQuotaEarningsScope.all : scope,
      release: serverFiltered ? MSXQuotaEarningsRelease.all : release,
      limit: limit,
    );
    if (slice.total == 0) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n();
    final colors = context.cvColors();
    final weekday = weekdayText(context, weekday: day.weekday) ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing8,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showDayLabel) ...[
            Text(
              msxQuotaEarningsDayLabel(day, weekday),
              key: dayKey,
              style: colors.textFirst.s16W500.copyWith(height: 1.3),
            ),
            const SizedBox(height: MSXUIConstants.spacing8),
          ],
          // 白底描边卡片：行与行之间用细分隔，多于上限时底部是查看更多。
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.bgFirst,
              borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.spacing16,
              ),
              child: Column(
                children: [
                  for (var index = 0; index < slice.visible.length; index++)
                    _EarningsEventRow(
                      day: day,
                      event: slice.visible[index],
                      showDivider:
                          index < slice.visible.length - 1 || slice.hasMore,
                      addToCalendar: addToCalendar,
                    ),
                  if (slice.hasMore)
                    _ViewMore(
                      label: l10n.quota_earnings_view_more('${slice.total}'),
                      onTap: onViewMore,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 系统日历没打开时提示失败。打开编辑页后由用户自己确认保存。
Future<void> _saveEarningsCalendar(
  BuildContext context,
  MSXQuotaEarningsCalendarDraft draft,
  MSXQuotaEarningsCalendarAdd add,
) async {
  final opened = await add(draft);
  if (!opened && context.mounted) {
    XCMToast.error(context.l10n().quota_earnings_calendar_add_failed);
  }
}

class _EarningsEventRow extends StatelessWidget {
  const _EarningsEventRow({
    required this.day,
    required this.event,
    required this.showDivider,
    required this.addToCalendar,
  });

  static const _calendarAdd = 'assets/images/icon/calendar_add.svg';

  final DateTime day;
  final MSXQuotaEarningsEvent event;
  final bool showDivider;
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final spotSymbol = msxQuotaEarningsRwaSpotSymbol(event.symbol);
    return GestureDetector(
      key: MSXQuotaEarningsDayList.eventKey(event.symbol),
      behavior: HitTestBehavior.opaque,
      // 整行进入对应 RWA 现货 K 线。没有可识别的交易对时不跳转。
      onTap: spotSymbol == null
          ? null
          : () {
              context.push(
                MSXRouterManifest.kLineMainPage(
                  type: MSXKlineMarketType.stock,
                  symbol: spotSymbol,
                  initPrice: '--',
                ),
              );
            },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: showDivider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: colors.borderSubtle)),
              )
            : null,
        // 币种信息来自 RWA 币种内存表：logo 取接口 logo，公司名取 fullName。
        // 表未加载或没有该币种时，回退到首字母占位和财报接口自带的公司名。
        child: MSXQuotaRwaCurrencyBuilder(
          symbol: event.symbol,
          builder: (context, currency) {
            final fullName = currency?.fullName?.trim() ?? '';
            final company = fullName.isNotEmpty ? fullName : event.company;
            final amountStyle = msxQuotaMacroAmountStyle(
              Localizations.localeOf(context),
            );
            // 左侧信息顶对齐：32 logo 贴着代码行，间距 10。右侧日历按钮在整行里垂直居中。
            return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MSXQuotaCoinIcon(
                  logo: currency?.logo,
                  symbol: event.symbol,
                  size: MSXUIConstants.px_32,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 代码可收缩。时段、自选、持仓按内容宽度紧跟其后，固定同一行。
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        event.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: colors.textFirst.s16W500.copyWith(height: 1.3),
                      ),
                    ),
                    if (event.session != null) ...[
                      const SizedBox(width: MSXUIConstants.spacing6),
                      _SessionTag(session: event.session!),
                    ],
                    if (event.showWatched) ...[
                      const SizedBox(width: MSXUIConstants.spacing6),
                      MSXQuotaCalendarMetaTag(label: l10n.futures_favorites),
                    ],
                    if (event.showHolding) ...[
                      const SizedBox(width: MSXUIConstants.spacing6),
                      MSXQuotaCalendarMetaTag(
                        label: l10n.futures_position_name,
                        brand: true,
                      ),
                    ],
                  ],
                ),
                if (company != null) ...[
                  const SizedBox(height: MSXUIConstants.spacing6),
                  Text(
                    company,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textSecond.s14W400.copyWith(height: 1.3),
                  ),
                ],
                const SizedBox(height: MSXUIConstants.spacing6),
                // 简体用万/亿，繁体（zh_TW / zh_HK / zh_MO）用萬/億，其它语言用 T/B/M/K。
                Text(
                  msxQuotaEarningsRevenueText(
                    l10n,
                    event,
                    chinese: amountStyle != MSXQuotaMacroAmountStyle.compact,
                    simplifiedChinese: amountStyle ==
                        MSXQuotaMacroAmountStyle.simplifiedChinese,
                  ),
                  style: colors.textSecond.s12W400.copyWith(height: 1.3),
                ),
              ],
            ),
          ),
              ],
            ),
          ),
          GestureDetector(
            key: MSXQuotaEarningsDayList.calendarAddKey(event.symbol),
            behavior: HitTestBehavior.opaque,
            // 只写手机日历，不把点击交给整行的 K 线跳转。
            onTap: () {
              final draft = msxQuotaEarningsCalendarDraft(
                l10n: l10n,
                day: day,
                event: event,
              );
              unawaited(
                _saveEarningsCalendar(
                  context,
                  draft,
                  addToCalendar ?? msxQuotaEarningsAddToPhoneCalendar,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(MSXUIConstants.spacing6),
              child: SvgPicture.asset(
                _calendarAdd,
                width: MSXUIConstants.px_24,
                height: MSXUIConstants.px_24,
                colorFilter: ColorFilter.mode(
                  colors.textFirst,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ],
      );
          },
        ),
      ),
    );
  }
}

/// 时段标签：灰底、16 高、左右 4、4 圆角，文字用主色。盘前、盘中、盘后沿用行情时段图标，时间待定不放图标。
class _SessionTag extends StatelessWidget {
  const _SessionTag({required this.session});

  final MSXQuotaEarningsSession session;

  MSXMarketSession? get _marketSession {
    switch (session) {
      case MSXQuotaEarningsSession.preMarket:
        return MSXMarketSession.preMarket;
      case MSXQuotaEarningsSession.regular:
        return MSXMarketSession.regular;
      case MSXQuotaEarningsSession.afterHours:
        return MSXMarketSession.afterHours;
      case MSXQuotaEarningsSession.pending:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final marketSession = _marketSession;
    final asset = marketSession == null
        ? null
        : MSXMarketSessionTag.iconAssetOf(marketSession);
    final iconColor = marketSession == null
        ? null
        : MSXMarketSessionTag.iconColorOf(marketSession, colors);
    return Container(
      height: MSXUIConstants.px_16,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing4),
      decoration: BoxDecoration(
        color: colors.bgGray,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (asset != null && iconColor != null) ...[
            SvgPicture.asset(
              asset,
              width: MSXMarketSessionTag.iconSize,
              height: MSXMarketSessionTag.iconSize,
              colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
            ),
            const SizedBox(width: MSXUIConstants.spacing4),
          ],
          Text(
            session.label(l10n),
            style: colors.textFirst.s10W400.copyWith(height: 1.3),
          ),
        ],
      ),
    );
  }
}

/// 自选、持仓标签。自选是灰底主色字；持仓是品牌浅底和品牌字。都是 16 高、2 圆角、10 Regular。
class MSXQuotaCalendarMetaTag extends StatelessWidget {
  const MSXQuotaCalendarMetaTag({
    super.key,
    required this.label,
    this.brand = false,
  });

  final String label;

  /// 持仓用品牌色，自选保持灰底。
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final foreground = brand ? colors.textBrand : colors.textFirst;
    return Container(
      height: MSXUIConstants.px_16,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing4),
      decoration: BoxDecoration(
        color: brand ? colors.bgBrand : colors.bgGray,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
      ),
      // 按文字宽度收缩。居中对齐会把标签拉成整行，从而掉到下一行。
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: foreground.s10W400.copyWith(height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _ViewMore extends StatelessWidget {
  const _ViewMore({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      key: MSXQuotaEarningsDayList.viewMoreKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: colors.textFirst.s14W400.copyWith(height: 1.3),
              ),
            ),
            SvgPicture.asset(
              'assets/images/icon/chevron_right.svg',
              width: MSXUIConstants.spacing16,
              height: MSXUIConstants.spacing16,
              colorFilter: ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
            ),
          ],
        ),
      ),
    );
  }
}
