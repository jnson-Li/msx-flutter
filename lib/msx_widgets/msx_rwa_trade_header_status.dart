import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// RWA 交易页共用的时段标签与涨跌幅，复用 K 线的图标和时段说明弹框。
class MSXRwaTradeHeaderStatus extends StatelessWidget {
  const MSXRwaTradeHeaderStatus({
    super.key,
    required this.session,
    required this.changeRate,
    required this.changeColor,
    this.sessionOf,
    this.loading = false,
    this.useServerState = false,
    this.loadingPlaceholderKey = skeletonKey,
  });

  final MSXRwaSpotSession? session;
  final String changeRate;
  final Color changeColor;
  final bool loading;
  final Key loadingPlaceholderKey;

  /// 现货下单限制只信接口 state，标签同步使用该状态，避免本地时间提前放开交易。
  final bool useServerState;

  /// 弹框通过回调读取最新排期，页面刷新后不沿用打开时的旧快照。
  final MSXRwaSpotSession? Function()? sessionOf;
  static const skeletonKey = Key('rwa_trade_header_status_skeleton');

  MSXRwaSpotSession? get _latest => sessionOf == null ? session : sessionOf!();

  @override
  Widget build(BuildContext context) {
    // 首次加载和切换币对时整行等高占位，防止标签到达后挤动涨跌幅。
    if (loading) {
      final line = context.cvColors().divideSecondLine;
      return Container(
        key: loadingPlaceholderKey,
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

    // 展示图标和排期共用 K 线组件；现货等待边界请求更新 state 后再切换标签，
    // 合约仍沿用原有排期解析。停牌和非交易时段都不展示图标，弹窗文案各自独立。
    final tag = MSXMarketSessionTag(
      session: useServerState
          ? msxRwaSessionFromCode(data.state) ?? MSXMarketSession.closed
          : resolveRwaSpotSession(data, data.now()),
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
      statusOverrideOf: () => _headerStatusOverride(
        useServerState: useServerState,
        latest: _latest,
      ),
    );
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

/// 现货弹窗跟随接口 state。合约停牌显示「停牌中」，非交易时段显示「非交易时段」。
MSXMarketSession? _headerStatusOverride({
  required bool useServerState,
  required MSXRwaSpotSession? latest,
}) {
  if (useServerState) {
    return msxRwaSessionFromCode(latest?.state);
  }
  if (latest == null) {
    return null;
  }
  if (latest.isHalted) {
    return MSXMarketSession.halted;
  }
  if (resolveRwaSpotSession(latest, latest.now()) ==
      MSXMarketSession.nonTrading) {
    return MSXMarketSession.nonTrading;
  }
  return null;
}
