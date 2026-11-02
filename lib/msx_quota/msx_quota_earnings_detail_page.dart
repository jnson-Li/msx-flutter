import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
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

  bool get _serverFiltered => widget.source != null;

  List<MSXQuotaEarningsEvent> get _events => _remoteItems ?? widget.events;

  @override
  void initState() {
    super.initState();
    _scope = widget.scope;
    _release = widget.release;
  }

  @override
  void dispose() {
    _disposed = true;
    _ticket++;
    super.dispose();
  }

  /// 详情页改筛选后按同一天重新请求。旧请求晚返回时丢弃。
  Future<void> _load() async {
    final source = widget.source;
    if (source == null) {
      return;
    }
    final ticket = ++_ticket;
    final scope = _scope;
    final release = _release;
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
                      scope: _scope,
                      release: _release,
                      onChanged: (scope, release) {
                        setState(() {
                          _scope = scope;
                          _release = release;
                        });
                        unawaited(_load());
                      },
                    ),
                    if (_loading || _events.isNotEmpty)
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
                        scope: _scope,
                        release: _release,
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
