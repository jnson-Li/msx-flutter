import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_funding_activity.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 所有合约交易市场的资金费率倒计时共用本地时间规则。
/// 交割页面展示交割日期，不把交割时间当成资金费结算周期。
bool usesFuturesFundingCountdown(
  MSXKlineMarketType marketType, {
  required bool isDelivery,
}) =>
    !isDelivery &&
    const {
      MSXKlineMarketType.uType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
      MSXKlineMarketType.deUType,
      MSXKlineMarketType.deCType,
      MSXKlineMarketType.forceType,
      MSXKlineMarketType.rwaFutures,
    }.contains(marketType);

/// 按结算时间戳减设备本地时间显示倒计时，不请求服务器校时或进行 RTT 判断。
class MSXPerpetualFundingCountdown extends StatefulWidget {
  const MSXPerpetualFundingCountdown({
    super.key,
    required this.symbol,
    required this.nextCollectionTime,
    required this.refresh,
    required this.builder,
    this.now,
    this.elapsedMilliseconds,
  });

  final String symbol;
  final int nextCollectionTime;
  final Future<void> Function() refresh;
  final Widget Function(BuildContext context, String text) builder;
  final DateTime Function()? now;
  final int Function()? elapsedMilliseconds;

  @override
  State<MSXPerpetualFundingCountdown> createState() =>
      _MSXPerpetualFundingCountdownState();
}

class _MSXPerpetualFundingCountdownState
    extends State<MSXPerpetualFundingCountdown> with MSXFundingActivity {
  Timer? _timer;
  bool _refreshing = false;
  int _generation = 0;
  int _retryAt = 0;
  final _retryClock = Stopwatch()..start();

  int get _elapsed =>
      widget.elapsedMilliseconds?.call() ?? _retryClock.elapsedMilliseconds;

  int get _now => (widget.now?.call() ?? DateTime.now()).millisecondsSinceEpoch;
  bool get _valid => widget.symbol.isNotEmpty && widget.nextCollectionTime > 0;

  @override
  void didUpdateWidget(MSXPerpetualFundingCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) {
      _generation++;
      _refreshing = false;
      _retryAt = 0;
    } else if (oldWidget.nextCollectionTime != widget.nextCollectionTime) {
      _retryAt = 0;
    }
    // 新周期响应随父组件重建立即显示，并重新对齐下一秒边界。
    _schedule();
  }

  // 恢复时按当前本地时间立即重算；暂停只取消调度，保留在途请求锁和重试节流。
  @override
  void onFundingActivityChanged(bool active) {
    if (active) {
      _tick();
    } else {
      _timer?.cancel();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (!fundingActive || widget.symbol.isEmpty) return;
    final remaining = widget.nextCollectionTime - _now;
    // 向下取整显示秒数，在整秒以下更新显示；不足一秒时仍调度到真实结算时点。
    // 缺失周期也补查真实接口；旧周期、空响应或异常按两秒重试，慢请求期间不并发。
    final delay = _valid && remaining > 0
        ? (remaining < 1000 ? remaining : remaining % 1000 + 1)
        : (_refreshing ? 1000 : (_retryAt - _elapsed).clamp(0, 2000));
    _timer = Timer(Duration(milliseconds: delay), _tick);
  }

  void _tick() {
    if (!mounted || !fundingActive) return;
    setState(() {});
    if (widget.symbol.isNotEmpty &&
        (!_valid || widget.nextCollectionTime <= _now) &&
        !_refreshing &&
        _elapsed >= _retryAt) {
      unawaited(_refresh());
    }
    _schedule();
  }

  Future<void> _refresh() async {
    final generation = _generation;
    _refreshing = true;
    try {
      await widget.refresh();
    } catch (error) {
      // 保留已到期的零值，限速重试；日志不输出账户、交易对或响应原文。
      logger.e('Funding countdown refresh failed: ${error.runtimeType}');
    } finally {
      if (mounted && generation == _generation) {
        _refreshing = false;
        // 显示与结算边界使用本地绝对时间；重试节流使用单调时间，
        // 避免设备改时导致重试卡住。新周期已返回时不残留旧周期的等待。
        _retryAt = widget.nextCollectionTime <= _now ? _elapsed + 2000 : 0;
        _schedule();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_valid) return widget.builder(context, '--:--:--');
    final remaining = widget.nextCollectionTime - _now;
    final seconds = remaining > 0 ? remaining ~/ 1000 : 0;
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return widget.builder(context, '$hours:$minutes:$secs');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _retryClock.stop();
    super.dispose();
  }
}
