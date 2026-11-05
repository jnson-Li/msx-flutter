import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';

/// 日历详情。筛选和日期与入口一致，列表不再截断。
class MSXQuotaEarningsDetailPage extends StatefulWidget {
  const MSXQuotaEarningsDetailPage({
    super.key,
    required this.day,
    required this.events,
    required this.scope,
    required this.release,
    this.source,
    this.addToCalendar,
    this.isLoggedIn,
  });

  static const backKey = Key('msx_quota_earnings_detail_back');

  final DateTime day;
  final List<MSXQuotaEarningsEvent> events;
  final MSXQuotaEarningsScope scope;
  final MSXQuotaEarningsRelease release;

  /// 详情里改筛选时按新的范围和时段重新请求。没有数据源时只在已有列表里过滤。
  final MSXQuotaEarningsSource? source;

  /// 和日历页共用的写入手机日历实现。
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  /// 为空时读当前登录态。未登录不展示范围，请求 scope 固定 ALL。
  final bool Function()? isLoggedIn;

  @override
  State<MSXQuotaEarningsDetailPage> createState() =>
      _MSXQuotaEarningsDetailPageState();
}

class _MSXQuotaEarningsDetailPageState
    extends State<MSXQuotaEarningsDetailPage> {
  late MSXQuotaEarningsScope _scope;
  late MSXQuotaEarningsRelease _release;
  List<MSXQuotaEarningsEvent>? _remoteItems;
  int _ticket = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _failed = false;
  bool _loggedIn = false;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSub;
  StreamSubscription<MSXLanChangeNotify>? _languageSub;

  bool get _serverFiltered => widget.source != null;

  bool _readLoggedIn() =>
      (widget.isLoggedIn ?? MSXUserInfoManager().isLogin)();

  MSXQuotaEarningsScope get _requestScope => msxQuotaEarningsRequestScope(
        loggedIn: _loggedIn,
        scope: _scope,
      );

  /// 未登录不展示发布时间筛选，请求 session 固定 ALL。
  MSXQuotaEarningsRelease get _requestRelease => msxQuotaEarningsRequestRelease(
        loggedIn: _loggedIn,
        release: _release,
      );

  List<MSXQuotaEarningsEvent> get _events => _remoteItems ?? widget.events;

  @override
  void initState() {
    super.initState();
    _loggedIn = _readLoggedIn();
    _scope = _loggedIn ? widget.scope : MSXQuotaEarningsScope.all;
    _release = _loggedIn ? widget.release : MSXQuotaEarningsRelease.all;
    if (widget.isLoggedIn == null) {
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
    // 详情沿用入口列表。切语言后公司名仍是旧语言，需按同一天重新请求。
    _languageSub = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      unawaited(_load());
    });
  }

  @override
  void didUpdateWidget(covariant MSXQuotaEarningsDetailPage oldWidget) {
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

  /// 详情页改筛选后按同一天重新请求。旧请求晚返回时丢弃。
  Future<void> _load() async {
    final source = widget.source;
    if (source == null) {
      return;
    }
    final ticket = ++_ticket;
    final scope = _requestScope;
    final release = _requestRelease;
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
        _remoteItems = const [];
      });
    }
    try {
      final items = await source.fetchDay(
        day: widget.day,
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
        '财报日历详情加载失败 type=${error.runtimeType}',
        stackTrace: stackTrace,
      );
      setState(() {
        _remoteItems = const [];
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DetailBar(title: context.l10n().quota_earnings_calendar_detail),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  // 日期和列表跟财报日历一样靠左。这里用默认居中时，日期星期会被挤到中间。
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MSXQuotaEarningsFilterBar(
                      scope: _requestScope,
                      release: _requestRelease,
                      showScope: _loggedIn,
                      showRelease: _loggedIn,
                      onChanged: (scope, release) {
                        setState(() {
                          _scope = scope;
                          _release = release;
                        });
                        unawaited(_load());
                      },
                    ),
                    // 当日无数据仍保留日期星期，加载失败才收起。
                    if (_loading || !_failed)
                      MSXQuotaEarningsDayHeader(day: widget.day),
                    if (_loading)
                      const MSXQuotaEarningsSkeleton()
                    else if (_failed)
                      MSXQuotaEarningsListFeedback(
                        failed: true,
                        onRetry: () => unawaited(_load()),
                      )
                    else if (_events.isEmpty)
                      const MSXQuotaEarningsListFeedback(failed: false)
                    else
                      MSXQuotaEarningsDayList(
                        day: widget.day,
                        events: _events,
                        scope: _requestScope,
                        release: _requestRelease,
                        serverFiltered: _serverFiltered,
                        showDayLabel: false,
                        addToCalendar: widget.addToCalendar,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 44 高导航。标题在整行居中，左侧 20 返回，右侧留同等空位。
class _DetailBar extends StatelessWidget {
  const _DetailBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: colors.textFirst.s18W500.copyWith(height: 1.3),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              key: MSXQuotaEarningsDetailPage.backKey,
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.spacing16,
                ),
                child: SvgPicture.asset(
                  'assets/images/icon/chevron_left.svg',
                  width: MSXUIConstants.px_20,
                  height: MSXUIConstants.px_20,
                  colorFilter: ColorFilter.mode(
                    colors.textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
