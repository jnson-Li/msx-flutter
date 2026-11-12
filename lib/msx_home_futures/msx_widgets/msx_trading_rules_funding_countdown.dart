import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_funding_activity.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';

/// 两个规则入口仅适配不同 Repository 的响应，计时和切周期沿用交易页组件。
class MSXTradingRulesFundingSnapshot {
  const MSXTradingRulesFundingSnapshot({
    required this.symbol,
    required this.fundingRate,
    required this.nextCollectionTime,
  });

  final String symbol;
  final String fundingRate;
  final int nextCollectionTime;

  String? get percentage {
    final rate = Decimal.tryParse(fundingRate);
    if (rate == null) return null;
    final percent = rate * Decimal.fromInt(100);
    // 只在展示边界截断至四位；全程使用 Decimal，不经过浮点百分比运算。
    final truncated = percent.shift(4).truncate().shift(-4);
    return '${truncated.toStringAsFixed(4)}%';
  }
}

class MSXTradingRulesFundingCountdown extends StatefulWidget {
  const MSXTradingRulesFundingCountdown({
    super.key,
    required this.symbol,
    required this.market,
    required this.load,
    required this.builder,
    this.now,
    this.elapsedMilliseconds,
  });

  final String symbol;
  final String market;
  final Future<MSXTradingRulesFundingSnapshot?> Function() load;
  final Widget Function(BuildContext context, String text) builder;
  final DateTime Function()? now;
  final int Function()? elapsedMilliseconds;

  @override
  State<MSXTradingRulesFundingCountdown> createState() =>
      _MSXTradingRulesFundingCountdownState();
}

class _MSXTradingRulesFundingCountdownState
    extends State<MSXTradingRulesFundingCountdown> with MSXFundingActivity {
  MSXTradingRulesFundingSnapshot? _snapshot;
  Timer? _retry;
  int _generation = 0;
  bool _loading = false;
  int _retryAt = 0;
  final _retryClock = Stopwatch()..start();
  int get _elapsed =>
      widget.elapsedMilliseconds?.call() ?? _retryClock.elapsedMilliseconds;

  // 初始加载、空数据重试和有效周期刷新共用页面活动状态；后台不创建重试计时器。
  @override
  void onFundingActivityChanged(bool active) {
    if (active && _snapshot == null) {
      _resumeInitialLoad();
    } else if (!active) {
      _retry?.cancel();
    }
  }

  @override
  void didUpdateWidget(MSXTradingRulesFundingCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol ||
        oldWidget.market != widget.market) {
      _generation++;
      _snapshot = null;
      _loading = false;
      _retry?.cancel();
      _retryAt = 0;
      _resumeInitialLoad();
    }
  }

  // 暂停期间保留初始加载的重试期限，快速切换可见性不能绕过两秒限速。
  void _resumeInitialLoad() {
    if (!fundingActive || _loading || widget.symbol.isEmpty) return;
    _retry?.cancel();
    final remaining = _retryAt - _elapsed;
    if (remaining > 0) {
      _retry =
          Timer(Duration(milliseconds: remaining), () => unawaited(_load()));
    } else {
      unawaited(_load());
    }
  }

  // 首次加载和到期刷新共用请求锁；换市场/币对及页面销毁后丢弃旧响应。
  // 无数据时独立限速重试；有效旧周期的重试交给共用倒计时，避免两套计时器重发。
  Future<void> _load() async {
    if (!fundingActive || _loading || widget.symbol.isEmpty) return;
    _loading = true;
    _retry?.cancel();
    final generation = _generation;
    try {
      final value = await widget.load();
      if (!mounted || generation != _generation) return;
      if (value != null &&
          value.symbol == widget.symbol &&
          value.nextCollectionTime > 0 &&
          value.percentage != null) {
        setState(() => _snapshot = value);
      }
    } catch (error) {
      logger.w('Trading rules funding refresh failed: ${error.runtimeType}');
    } finally {
      if (mounted && generation == _generation) {
        _loading = false;
        if (_snapshot == null) {
          _retryAt = _elapsed + 2000;
          _resumeInitialLoad();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _snapshot;
    if (value == null) return widget.builder(context, '--/--');
    return MSXPerpetualFundingCountdown(
      key: ValueKey('${widget.market}:${widget.symbol}'),
      symbol: widget.symbol,
      nextCollectionTime: value.nextCollectionTime,
      refresh: _load,
      now: widget.now,
      elapsedMilliseconds: widget.elapsedMilliseconds,
      builder: (context, text) =>
          widget.builder(context, '${value.percentage}/$text'),
    );
  }

  @override
  void dispose() {
    _retry?.cancel();
    _retryClock.stop();
    super.dispose();
  }
}
