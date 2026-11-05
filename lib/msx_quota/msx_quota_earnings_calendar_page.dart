import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_calendar_dates.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

enum _EarningsFilterKind { scope, release }

/// 美股财报日历。顶部是设备时区周历，下面是范围、发布时间和当日财报。
/// 超过 5 条时只露出前 5 条，查看更多进入日历详情。
class MSXQuotaEarningsCalendarPage extends StatefulWidget {
  const MSXQuotaEarningsCalendarPage({
    super.key,
    this.events,
    this.source,
    this.now,
    this.addToCalendar,
    this.isLoggedIn,
  });

  /// 直接注入当日财报时不再请求接口，测试用。
  final List<MSXQuotaEarningsEvent>? events;

  /// 为空且没有 [events] 时请求公开财报接口。
  final MSXQuotaEarningsSource? source;

  /// 注入当前时刻，用来确定初始选中日。
  final DateTime Function()? now;

  /// 为空时把财报交给系统日历。测试可替换成不打开系统界面的实现。
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  /// 为空时读当前登录态。未登录不展示范围，请求 scope 固定 ALL。
  final bool Function()? isLoggedIn;

  static const scopeKey = Key('msx_quota_earnings_scope');
  static const releaseKey = Key('msx_quota_earnings_release');

  @override
  State<MSXQuotaEarningsCalendarPage> createState() =>
      _MSXQuotaEarningsCalendarPageState();
}

class _MSXQuotaEarningsCalendarPageState
    extends State<MSXQuotaEarningsCalendarPage> {
  MSXQuotaEarningsScope _scope = MSXQuotaEarningsScope.all;
  MSXQuotaEarningsRelease _release = MSXQuotaEarningsRelease.all;
  _EarningsFilterKind? _opening;
  late DateTime _day;
  late final MSXQuotaEarningsSource _source;
  List<MSXQuotaEarningsEvent> _remoteItems = const [];
  int _ticket = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _failed = false;
  bool _loggedIn = false;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSub;
  StreamSubscription<MSXLanChangeNotify>? _languageSub;

  bool get _usesRemote => widget.events == null;

  bool _readLoggedIn() => (widget.isLoggedIn ?? MSXUserInfoManager().isLogin)();

  /// 未登录忽略已选的自选或持仓。
  MSXQuotaEarningsScope get _requestScope => msxQuotaEarningsRequestScope(
        loggedIn: _loggedIn,
        scope: _scope,
      );

  /// 未登录不展示发布时间筛选，请求 session 固定 ALL。
  MSXQuotaEarningsRelease get _requestRelease => msxQuotaEarningsRequestRelease(
        loggedIn: _loggedIn,
        release: _release,
      );

  List<MSXQuotaEarningsEvent> get _shown => widget.events ?? _remoteItems;

  @override
  void initState() {
    super.initState();
    _source = widget.source ?? MSXQuotaEarningsRepository();
    _day = MSXCalendarDates.localDate((widget.now ?? DateTime.now)());
    _loggedIn = _readLoggedIn();
    if (widget.isLoggedIn == null) {
      // 登录或退出后刷新范围筛选。退出时丢掉自选和持仓，避免继续请求 WATCH。
      _loginSub = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
        if (!mounted || event.isLogin == _loggedIn) {
          return;
        }
        setState(() {
          _loggedIn = event.isLogin;
          if (!event.isLogin) {
            _scope = MSXQuotaEarningsScope.all;
            _release = MSXQuotaEarningsRelease.all;
          }
        });
        unawaited(_load());
      });
    }
    // 公司名由接口按请求语言返回。页面被 Tab 保住时，切语言不会重建，需主动重拉。
    _languageSub = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      unawaited(_load());
    });
    if (_usesRemote) {
      _loading = true;
      // 首帧后再请求，避免加载回调发生在 initState 里。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) {
          unawaited(_load());
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant MSXQuotaEarningsCalendarPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final loggedIn = _readLoggedIn();
    if (loggedIn == _loggedIn) {
      return;
    }
    _loggedIn = loggedIn;
    if (!loggedIn) {
      _scope = MSXQuotaEarningsScope.all;
      _release = MSXQuotaEarningsRelease.all;
    }
    unawaited(_load());
  }

  @override
  void dispose() {
    _disposed = true;
    _ticket++;
    _loginSub?.cancel();
    _languageSub?.cancel();
    super.dispose();
  }

  /// 日期或筛选变化后重新请求。后返回的旧请求不能盖住新结果。
  Future<void> _load() async {
    if (!_usesRemote) {
      return;
    }
    final ticket = ++_ticket;
    final day = _day;
    final scope = _requestScope;
    final release = _requestRelease;
    // 新请求开始就清掉上一天的结果，避免旧财报留在新日期下面。
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
        _remoteItems = const [];
      });
    }
    try {
      final items = await _source.fetchDay(
        day: day,
        scope: scope,
        release: release,
      );
      if (_disposed || ticket != _ticket) {
        return;
      }
      setState(() {
        _remoteItems = items;
        _loading = false;
        _failed = false;
      });
    } catch (error, stackTrace) {
      if (_disposed || ticket != _ticket) {
        return;
      }
      logger.e(
        '财报日历加载失败 type=${error.runtimeType}',
        stackTrace: stackTrace,
      );
      setState(() {
        _remoteItems = const [];
        _loading = false;
        _failed = true;
      });
    }
  }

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
        selectedId:
            kind == _EarningsFilterKind.scope ? _scope.name : _release.name,
        items: _items(kind, l10n),
        onSelected: (id) {
          _apply(kind, id);
          Navigator.of(context).pop();
        },
      );
    } finally {
      if (mounted) {
        setState(() => _opening = null);
      }
    }
  }

  /// 范围和发布时间各自的选项。id 用枚举名，文案走本地化。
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

  void _openDetail() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => MSXQuotaEarningsDetailPage(
          day: _day,
          events: _shown,
          scope: _requestScope,
          release: _requestRelease,
          source: _usesRemote ? _source : null,
          addToCalendar: widget.addToCalendar,
          isLoggedIn: widget.isLoggedIn,
        ),
      ),
    );
  }

  bool get _hasFilter =>
      _loggedIn &&
      (_scope != MSXQuotaEarningsScope.all ||
          _release != MSXQuotaEarningsRelease.all);

  /// 两个筛选都回到全部，并按全部重新请求当天数据。
  void _clearFilters() {
    setState(() {
      _scope = MSXQuotaEarningsScope.all;
      _release = MSXQuotaEarningsRelease.all;
    });
    unawaited(_load());
  }

  void _apply(_EarningsFilterKind kind, String id) {
    setState(() {
      if (kind == _EarningsFilterKind.scope) {
        _scope = MSXQuotaEarningsScope.values.byName(id);
      } else {
        _release = MSXQuotaEarningsRelease.values.byName(id);
      }
    });
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    // 日历和筛选一起滚动。展开月历后仍能看到底部箭头和两枚筛选。
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXCalendar(
            now: widget.now,
            onSelectedDateChanged: (day) {
              setState(() => _day = day);
              unawaited(_load());
            },
          ),
          // 筛选行高 44、左右 16。胶囊按文案撑开，清除贴在最右侧。
          // 未登录没有范围和发布时间两枚筛选，整行不占位。
          if (_loggedIn)
            SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.spacing16,
                ),
                child: Row(
                  children: [
                    if (_loggedIn) ...[
                      _EarningsFilterChip(
                        key: MSXQuotaEarningsCalendarPage.scopeKey,
                        label: _scope.chipLabel(l10n),
                        expanded: _opening == _EarningsFilterKind.scope,
                        onTap: () => _open(_EarningsFilterKind.scope),
                      ),
                      const SizedBox(width: MSXUIConstants.spacing8),
                    ],
                    if (_loggedIn)
                      _EarningsFilterChip(
                        key: MSXQuotaEarningsCalendarPage.releaseKey,
                        label: _release.chipLabel(l10n),
                        expanded: _opening == _EarningsFilterKind.release,
                        onTap: () => _open(_EarningsFilterKind.release),
                      ),
                    if (_hasFilter) ...[
                      const Spacer(),
                      MSXQuotaEarningsClearButton(onPressed: _clearFilters),
                    ],
                  ],
                ),
              ),
            ),
          // 选中日的日期星期：加载中、有数据和当日无数据都留在筛选下，加载失败才收起。
          if (_loading || !_failed)
            MSXQuotaEarningsDayHeader(day: _day),
          if (_usesRemote && _loading)
            const MSXQuotaEarningsSkeleton()
          else if (_usesRemote && _failed)
            MSXQuotaEarningsListFeedback(
              failed: true,
              onRetry: () => unawaited(_load()),
            )
          else if (_shown.isEmpty)
            const MSXQuotaEarningsListFeedback(failed: false)
          else
            MSXQuotaEarningsDayList(
              day: _day,
              events: _shown,
              scope: _requestScope,
              release: _requestRelease,
              limit: msxQuotaEarningsPreviewLimit,
              serverFiltered: _usesRemote,
              showDayLabel: false,
              onViewMore: _openDetail,
              addToCalendar: widget.addToCalendar,
            ),
        ],
      ),
    );
  }
}

/// 28 高筛选胶囊：输入底、6 圆角、14 Medium。箭头是 16 的实心三角，展开时旋转 180 度。
class _EarningsFilterChip extends StatelessWidget {
  const _EarningsFilterChip({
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
