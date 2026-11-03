import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';
import 'package:msx/msx_widgets/msx_calendar_dates.dart';

/// 美股分红日历。顶部是设备时区周历，下面是范围和当日分红。
/// 没有发布时间筛选，列表也不展示盘前、盘中、盘后。超过 5 条时只露出前 5 条。
/// 接口尚未接入，没有注入数据时展示空列表，不发起请求。
class MSXQuotaDividendCalendarPage extends StatefulWidget {
  const MSXQuotaDividendCalendarPage({
    super.key,
    this.events,
    this.now,
    this.addToCalendar,
    this.isLoggedIn,
  });

  /// 直接注入当日分红。为空时展示空列表。
  final List<MSXQuotaDividendEvent>? events;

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
  bool _loggedIn = false;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSub;

  bool _readLoggedIn() => (widget.isLoggedIn ?? MSXUserInfoManager().isLogin)();

  /// 未登录忽略已选的自选或持仓。
  MSXQuotaEarningsScope get _requestScope => msxQuotaEarningsRequestScope(
        loggedIn: _loggedIn,
        scope: _scope,
      );

  List<MSXQuotaDividendEvent> get _events => widget.events ?? const [];

  @override
  void initState() {
    super.initState();
    _day = MSXCalendarDates.localDate((widget.now ?? DateTime.now)());
    _loggedIn = _readLoggedIn();
    if (widget.isLoggedIn == null) {
      // 登录或退出后刷新范围筛选。退出时丢掉自选和持仓。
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
    // 这次重建会读到新的登录态，不必再 setState。
    _loggedIn = loggedIn;
    if (!loggedIn) {
      _scope = MSXQuotaEarningsScope.all;
    }
  }

  @override
  void dispose() {
    _loginSub?.cancel();
    super.dispose();
  }

  void _openDetail() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => MSXQuotaDividendDetailPage(
          day: _day,
          events: _events,
          scope: _requestScope,
          addToCalendar: widget.addToCalendar,
          isLoggedIn: widget.isLoggedIn,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = msxQuotaDividendSlice(
      events: _events,
      scope: _requestScope,
    );
    // 日历和筛选一起滚动。日期只在当天有分红时留在筛选下面。
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXCalendar(
            now: widget.now,
            onSelectedDateChanged: (day) => setState(() => _day = day),
          ),
          MSXQuotaDividendFilterBar(
            scope: _requestScope,
            showScope: _loggedIn,
            onChanged: (scope) => setState(() => _scope = scope),
          ),
          if (shown.total > 0) MSXQuotaEarningsDayHeader(day: _day),
          if (shown.total == 0)
            const MSXQuotaDividendListFeedback()
          else
            MSXQuotaDividendDayList(
              day: _day,
              events: _events,
              scope: _requestScope,
              limit: msxQuotaDividendPreviewLimit,
              onViewMore: _openDetail,
              addToCalendar: widget.addToCalendar,
            ),
        ],
      ),
    );
  }
}
