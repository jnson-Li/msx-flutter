import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';

/// 派息日历详情。筛选和日期与入口一致，列表不再截断。没有发布时间。
class MSXQuotaDividendDetailPage extends StatefulWidget {
  const MSXQuotaDividendDetailPage({
    super.key,
    required this.day,
    required this.events,
    required this.scope,
    this.source,
    this.addToCalendar,
    this.isLoggedIn,
  });

  static const backKey = Key('msx_quota_dividend_detail_back');

  final DateTime day;
  final List<MSXQuotaDividendEvent> events;
  final MSXQuotaEarningsScope scope;

  /// 详情里改范围时按新的范围重新请求。没有数据源时只在已有列表里过滤。
  final MSXQuotaDividendSource? source;

  /// 和日历页共用的写入手机日历实现。
  final MSXQuotaEarningsCalendarAdd? addToCalendar;

  /// 为空时读当前登录态。未登录不展示范围。
  final bool Function()? isLoggedIn;

  @override
  State<MSXQuotaDividendDetailPage> createState() =>
      _MSXQuotaDividendDetailPageState();
}

class _MSXQuotaDividendDetailPageState
    extends State<MSXQuotaDividendDetailPage> {
  late MSXQuotaEarningsScope _scope;
  List<MSXQuotaDividendEvent>? _remoteItems;
  int _ticket = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _failed = false;
  bool _loggedIn = false;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSub;
  StreamSubscription<MSXLanChangeNotify>? _languageSub;

  bool get _serverFiltered => widget.source != null;

  bool _readLoggedIn() => (widget.isLoggedIn ?? MSXUserInfoManager().isLogin)();

  MSXQuotaEarningsScope get _requestScope => msxQuotaEarningsRequestScope(
        loggedIn: _loggedIn,
        scope: _scope,
      );

  List<MSXQuotaDividendEvent> get _events => _remoteItems ?? widget.events;

  @override
  void initState() {
    super.initState();
    _loggedIn = _readLoggedIn();
    _scope = _loggedIn ? widget.scope : MSXQuotaEarningsScope.all;
    if (widget.isLoggedIn == null) {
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
    // 详情沿用入口列表。切语言后公司名仍是旧语言，需按同一天重新请求。
    _languageSub = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      unawaited(_load());
    });
  }

  @override
  void didUpdateWidget(covariant MSXQuotaDividendDetailPage oldWidget) {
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

  /// 详情页改范围后按同一天重新请求。旧请求晚返回时丢弃。
  Future<void> _load() async {
    final source = widget.source;
    if (source == null) {
      return;
    }
    final ticket = ++_ticket;
    final scope = _requestScope;
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
        _remoteItems = const [];
      });
    }
    try {
      final items = await source.fetchDay(day: widget.day, scope: scope);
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
        '派息日历详情加载失败 type=${error.runtimeType}',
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
    final shown = msxQuotaDividendSlice(
      events: _events,
      scope: _serverFiltered ? MSXQuotaEarningsScope.all : _requestScope,
    );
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
                  // 日期和列表跟日历页一样靠左。默认居中时，日期星期会被挤到中间。
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MSXQuotaDividendFilterBar(
                      scope: _requestScope,
                      showScope: _loggedIn,
                      onChanged: (scope) {
                        setState(() => _scope = scope);
                        unawaited(_load());
                      },
                    ),
                    // 当日无数据仍保留日期星期，加载失败才收起。
                    if (_loading || !_failed)
                      MSXQuotaEarningsDayHeader(day: widget.day),
                    if (_loading)
                      const MSXQuotaEarningsSkeleton()
                    else if (_failed)
                      MSXQuotaDividendListFeedback(
                        failed: true,
                        onRetry: () => unawaited(_load()),
                      )
                    else if (shown.total == 0)
                      const MSXQuotaDividendListFeedback()
                    else
                      MSXQuotaDividendDayList(
                        day: widget.day,
                        events: _events,
                        scope: _requestScope,
                        serverFiltered: _serverFiltered,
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
              key: MSXQuotaDividendDetailPage.backKey,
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
