import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_calendar_dates.dart';

/// 美股派息日历。顶部是设备时区周历，下面是范围和当日派息。
/// 没有发布时间筛选，列表也不展示盘前、盘中、盘后。超过 5 条时只露出前 5 条。
class MSXQuotaDividendCalendarPage extends StatefulWidget {
  const MSXQuotaDividendCalendarPage({
    super.key,
    this.events,
    this.source,
    this.now,
    this.addToCalendar,
    this.isLoggedIn,
  });

  /// 直接注入当日派息时不再请求接口，测试用。
  final List<MSXQuotaDividendEvent>? events;

  /// 为空且没有 [events] 时请求公开派息接口。
  final MSXQuotaDividendSource? source;

  /// 注入当前时刻，用来确定初始选中日。
  final DateTime Function()? now;

  /// 为空时把分红交给系统日历。测试可替换成不打开系统界面的实现。
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  /// 为空时读当前登录态。未登录不展示范围。
  final bool Function()? isLoggedIn;

  static const scopeKey = MSXQuotaDividendFilterBar.defaultScopeKey;

  @override
  State<MSXQuotaDividendCalendarPage> createState() =>
      _MSXQuotaDividendCalendarPageState();
}

class _MSXQuotaDividendCalendarPageState
    extends State<MSXQuotaDividendCalendarPage> {
  MSXQuotaEarningsScope _scope = MSXQuotaEarningsScope.all;
  late DateTime _day;
  late final MSXQuotaDividendSource _source;
  List<MSXQuotaDividendEvent> _remoteItems = const [];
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

  List<MSXQuotaDividendEvent> get _shown => widget.events ?? _remoteItems;

  @override
  void initState() {
    super.initState();
    _source = widget.source ?? MSXQuotaDividendRepository();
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
  void didUpdateWidget(covariant MSXQuotaDividendCalendarPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final loggedIn = _readLoggedIn();
    if (loggedIn == _loggedIn) {
      return;
    }
    _loggedIn = loggedIn;
    if (!loggedIn) {
      _scope = MSXQuotaEarningsScope.all;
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

  /// 日期或范围变化后重新请求。后返回的旧请求不能盖住新结果。
  Future<void> _load() async {
    if (!_usesRemote) {
      return;
    }
    final ticket = ++_ticket;
    final day = _day;
    final scope = _requestScope;
    // 新请求开始就清掉上一天的结果，避免旧派息留在新日期下面。
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
        _remoteItems = const [];
      });
    }
    try {
      final items = await _source.fetchDay(day: day, scope: scope);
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
        '派息日历加载失败 type=${error.runtimeType}',
        stackTrace: stackTrace,
      );
      setState(() {
        _remoteItems = const [];
        _loading = false;
        _failed = true;
      });
    }
  }

  void _openDetail() {
    Navigator.of(context).push(
      MSXPerformancePageRoute<void>(
        builder: (context) => MSXQuotaDividendDetailPage(
          day: _day,
          events: _shown,
          scope: _requestScope,
          source: _usesRemote ? _source : null,
          addToCalendar: widget.addToCalendar,
          isLoggedIn: widget.isLoggedIn,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 接口已按范围过滤。watched 还没返回时，不能再按本地标签把结果筛空。
    final shown = msxQuotaDividendSlice(
      events: _shown,
      scope: _usesRemote ? MSXQuotaEarningsScope.all : _requestScope,
    );
    // 日历和筛选一起滚动。日期星期在加载中、有数据和当日无数据时留在筛选下。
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
          MSXQuotaDividendFilterBar(
            scope: _requestScope,
            showScope: _loggedIn,
            onChanged: (scope) {
              setState(() => _scope = scope);
              unawaited(_load());
            },
          ),
          if (_loading || !_failed) MSXQuotaEarningsDayHeader(day: _day),
          if (_usesRemote && _loading)
            const MSXQuotaEarningsSkeleton()
          else if (_usesRemote && _failed)
            MSXQuotaDividendListFeedback(
              failed: true,
              onRetry: () => unawaited(_load()),
            )
          else if (shown.total == 0)
            const MSXQuotaDividendListFeedback()
          else
            MSXQuotaDividendDayList(
              day: _day,
              events: _shown,
              scope: _requestScope,
              limit: msxQuotaDividendPreviewLimit,
              serverFiltered: _usesRemote,
              onViewMore: _openDetail,
              addToCalendar: widget.addToCalendar,
            ),
        ],
      ),
    );
  }
}
