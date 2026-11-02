import 'package:flutter/material.dart';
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
  });

  static const backKey = Key('msx_quota_earnings_detail_back');

  final DateTime day;
  final List<MSXQuotaEarningsEvent> events;
  final MSXQuotaEarningsScope scope;
  final MSXQuotaEarningsRelease release;

  @override
  State<MSXQuotaEarningsDetailPage> createState() =>
      _MSXQuotaEarningsDetailPageState();
}

class _MSXQuotaEarningsDetailPageState
    extends State<MSXQuotaEarningsDetailPage> {
  late MSXQuotaEarningsScope _scope;
  late MSXQuotaEarningsRelease _release;

  @override
  void initState() {
    super.initState();
    _scope = widget.scope;
    _release = widget.release;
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
                  children: [
                    MSXQuotaEarningsFilterBar(
                      scope: _scope,
                      release: _release,
                      onChanged: (scope, release) {
                        setState(() {
                          _scope = scope;
                          _release = release;
                        });
                      },
                    ),
                    MSXQuotaEarningsDayList(
                      day: widget.day,
                      events: widget.events,
                      scope: _scope,
                      release: _release,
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
