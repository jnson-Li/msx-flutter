import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// RWA 合约标题第二行：时段标签在前、涨跌幅在后，无状态时只显示涨跌幅。
class MSXRwaFuturesHeaderStatus extends StatelessWidget {
  const MSXRwaFuturesHeaderStatus({
    super.key,
    required this.session,
    required this.changeRate,
    required this.changeColor,
    this.sessionOf,
    this.loading = false,
  });

  final MSXRwaSpotSession? session;
  final String changeRate;
  final Color changeColor;
  final bool loading;

  static const skeletonKey = Key('rwa_futures_header_status_skeleton');

  /// 已打开的弹窗仍读取父级最新响应，避免刷新时段后继续使用旧排期。
  final MSXRwaSpotSession? Function()? sessionOf;

  MSXRwaSpotSession? get _latest => sessionOf == null ? session : sessionOf!();

  @override
  Widget build(BuildContext context) {
    // 首次加载和切换币对时整行静态占位，不播放扫光，避免涨跌幅随后被标签推向右侧。
    if (loading) {
      final line = context.cvColors().divideSecondLine;
      return Container(
        key: skeletonKey,
        width: 100,
        height: MSXMarketSessionTag.height,
        decoration: BoxDecoration(
          color: line.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    final data = session;
    final rate = Text(
      changeRate,
      style: context.font12().copyWith(
            color: changeColor,
            fontWeight: FontWeight.w600,
          ),
    );
    if (data == null || data.state.trim().isEmpty) return rate;
    // 标签、图标与 K 线共用同一解析规则；弹窗使用服务器校时及最新时段表。
    final tag = MSXMarketSessionTag(
      session: resolveRwaSpotSession(data, data.now()),
      schedule: data.toSchedule(),
      clock: () => _latest?.now() ?? DateTime.now().toUtc(),
      scheduleOf: () => _latest?.toSchedule(),
      currentIndexOf: () {
        final latest = _latest;
        if (latest == null || latest.isHalted) return null;
        final window = currentRwaSpotSessionWindow(latest, latest.now());
        if (window == null) return -1;
        return latest.sessions.indexOf(window);
      },
      statusOverrideOf: () =>
          _latest?.isHalted == true ? MSXMarketSession.nonTrading : null,
    );
    // 时段与涨跌幅并排展示；涨跌幅没有数据时不预留间距。
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tag,
        if (changeRate.trim().isNotEmpty) ...[
          const SizedBox(width: 4),
          rate,
        ],
      ],
    );
  }
}
