import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings_phone_calendar.dart';
import 'package:msx/msx_quota/msx_quota_rwa_currency.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

/// 范围胶囊。打开时箭头朝上，点选后回调新的范围。未登录不展示。
class MSXQuotaDividendFilterBar extends StatefulWidget {
  const MSXQuotaDividendFilterBar({
    super.key,
    required this.scope,
    required this.onChanged,
    this.showScope = true,
    this.scopeKey = MSXQuotaDividendFilterBar.defaultScopeKey,
  });

  static const defaultScopeKey = Key('msx_quota_dividend_scope');

  final MSXQuotaEarningsScope scope;

  /// 未登录不展示范围。自选和持仓依赖登录态。
  final bool showScope;
  final ValueChanged<MSXQuotaEarningsScope> onChanged;
  final Key scopeKey;

  @override
  State<MSXQuotaDividendFilterBar> createState() =>
      _MSXQuotaDividendFilterBarState();
}

class _MSXQuotaDividendFilterBarState extends State<MSXQuotaDividendFilterBar> {
  bool _opening = false;

  /// 打开范围单选。当前项打勾，点选后收起；点关闭则保持原选择。
  Future<void> _open() async {
    if (_opening) {
      return;
    }
    setState(() => _opening = true);
    final l10n = context.l10n();
    try {
      await showMSXPopupFilter(
        context,
        title: l10n.quota_earnings_scope,
        selectedId: widget.scope.name,
        items: [
          for (final item in MSXQuotaEarningsScope.values)
            MSXPopupFilterItem(id: item.name, label: item.label(l10n)),
        ],
        onSelected: (id) {
          widget.onChanged(MSXQuotaEarningsScope.values.byName(id));
          Navigator.of(context).pop();
        },
      );
    } finally {
      if (mounted) {
        setState(() => _opening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showScope) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n();
    final filtered = widget.scope != MSXQuotaEarningsScope.all;
    // 筛选行：高 44、左右 16。只有范围胶囊，不放发布时间。
    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing16,
        ),
        child: Row(
          children: [
            _DividendFilterChip(
              key: widget.scopeKey,
              label: widget.scope.label(l10n),
              expanded: _opening,
              onTap: _open,
            ),
            if (filtered) ...[
              const Spacer(),
              MSXQuotaEarningsClearButton(
                onPressed: () => widget.onChanged(MSXQuotaEarningsScope.all),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 28 高筛选胶囊：输入底、6 圆角、14 Medium。箭头是 16 的实心三角，展开时旋转 180 度。
class _DividendFilterChip extends StatelessWidget {
  const _DividendFilterChip({
    super.key,
    required this.label,
    required this.expanded,
    required this.onTap,
  });

  static const _arrow = 'assets/images/icon/dropdown_arrow_down.svg';

  final String label;
  final bool expanded;
  final VoidCallback onTap;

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
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: colors.textFirst.s14W500.copyWith(height: 1.3),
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

/// 当日无派息或加载失败。容器分别高 240、260，上下 40，内容垂直居中。
class MSXQuotaDividendListFeedback extends StatelessWidget {
  const MSXQuotaDividendListFeedback({
    super.key,
    this.failed = false,
    this.onRetry,
  });

  static const emptyKey = Key('msx_quota_dividend_empty');
  static const failedKey = Key('msx_quota_dividend_failed');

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
                    title: l10n.quota_dividend_empty_title,
                    description: l10n.quota_earnings_empty_desc,
                  ),
          ),
        ),
      ),
    );
  }
}

/// 选中日的分红卡片。超过上限时底部放查看更多，总数是筛选后的全部条数。
class MSXQuotaDividendDayList extends StatelessWidget {
  const MSXQuotaDividendDayList({
    super.key,
    required this.day,
    required this.events,
    required this.scope,
    this.limit,
    this.onViewMore,
    this.addToCalendar,
    this.serverFiltered = false,
  });

  static const viewMoreKey = Key('msx_quota_dividend_view_more');

  static Key eventKey(String symbol) => Key('msx_quota_dividend_event_$symbol');

  static Key calendarAddKey(String symbol) =>
      Key('msx_quota_dividend_calendar_$symbol');

  final DateTime day;
  final List<MSXQuotaDividendEvent> events;
  final MSXQuotaEarningsScope scope;

  /// 为空时展示筛选后的全部。日历页传 5。
  final int? limit;
  final VoidCallback? onViewMore;

  /// 为空时打开系统日历编辑页。测试可换成记录草稿的实现。
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  /// 接口已经按范围过滤时，页面只做条数截断。watched 尚未返回时不能再本地筛掉。
  final bool serverFiltered;

  @override
  Widget build(BuildContext context) {
    final slice = msxQuotaDividendSlice(
      events: events,
      scope: serverFiltered ? MSXQuotaEarningsScope.all : scope,
      limit: limit,
    );
    if (slice.total == 0) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing8,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing16,
      ),
      child: DecoratedBox(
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
                _DividendEventRow(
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
    );
  }
}

/// 系统日历没打开时提示失败。打开编辑页后由用户自己确认保存。
Future<void> _saveDividendCalendar(
  BuildContext context,
  MSXQuotaEarningsCalendarDraft draft,
  MSXQuotaEarningsCalendarAdd add,
) async {
  final opened = await add(draft);
  if (!opened && context.mounted) {
    XCMToast.error(context.l10n().quota_earnings_calendar_add_failed);
  }
}

class _DividendEventRow extends StatelessWidget {
  const _DividendEventRow({
    required this.day,
    required this.event,
    required this.showDivider,
    required this.addToCalendar,
  });

  static const _calendarAdd = 'assets/images/icon/calendar_add.svg';

  final DateTime day;
  final MSXQuotaDividendEvent event;
  final bool showDivider;
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final spotSymbol = event.spotSymbol;
    return GestureDetector(
      key: MSXQuotaDividendDayList.eventKey(event.symbol),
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
        // 表未加载或没有该币种时，回退到首字母占位和派息接口自带的公司名。
        child: MSXQuotaRwaCurrencyBuilder(
          symbol: event.pair.trim().isNotEmpty ? event.pair : event.symbol,
          builder: (context, currency) {
            final fullName = currency?.fullName?.trim() ?? '';
            final companyLabel =
                fullName.isNotEmpty ? fullName : event.nameLabel;
            return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                  // 代码可收缩。自选、持仓按内容宽度紧跟其后，不放盘前盘后。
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
                      if (event.showWatched) ...[
                        const SizedBox(width: MSXUIConstants.spacing6),
                        _MetaTag(label: l10n.futures_favorites),
                      ],
                      if (event.showHolding) ...[
                        const SizedBox(width: MSXUIConstants.spacing6),
                        _MetaTag(label: l10n.futures_position_name),
                      ],
                    ],
                  ),
                  // 公司名始终占一行。接口没返回 name 时用 --，避免副标题直接消失。
                  const SizedBox(height: MSXUIConstants.spacing4),
                  Text(
                    companyLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textSecond.s14W400.copyWith(height: 1.3),
                  ),
                  // 派息说明：有普通现金就写普通分红，有特别现金就再写一行。没返回的类型不占位。
                  ...event.dividendLines(l10n).map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(
                            top: MSXUIConstants.spacing4,
                          ),
                          child: Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: colors.textSecond.s12W400.copyWith(
                              height: 1.3,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            GestureDetector(
              key: MSXQuotaDividendDayList.calendarAddKey(event.symbol),
              behavior: HitTestBehavior.opaque,
              // 只写手机日历，不把点击交给整行的 K 线跳转。
              onTap: () {
                final draft = msxQuotaDividendCalendarDraft(
                  l10n: l10n,
                  day: day,
                  event: event,
                );
                unawaited(
                  _saveDividendCalendar(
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

/// 自选、持仓：16 高、2 圆角，文字用次级色。
class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      height: MSXUIConstants.px_16,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing4),
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
      ),
      // 按文字宽度收缩。居中对齐会把标签拉成整行，从而掉到下一行。
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: colors.textSecond.s10W400.copyWith(height: 1.3),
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
      key: MSXQuotaDividendDayList.viewMoreKey,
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
