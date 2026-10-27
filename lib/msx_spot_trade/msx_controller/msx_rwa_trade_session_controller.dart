import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// 交易页只信接口 state，时间边界仅触发重拉，不在本地推断开市或休市。
class MSXRwaTradeSessionController extends ValueNotifier<MSXRwaSpotSession?> {
  MSXRwaTradeSessionController({required this.fetch}) : super(null);

  final Future<MSXRwaSpotSession?> Function(int symbolId) fetch;
  Timer? _timer;
  int? _symbolId;
  int _generation = 0;
  bool _active = false;

  bool get showClosed => value?.state.toUpperCase() == 'CLOSED';

  bool allowsOrder({required bool isMarket}) {
    final state = value?.state.toUpperCase();
    if (state == 'HALTED') return false;
    return state != 'CLOSED' || !isMarket;
  }

  /// 首次进入、切换币对和恢复可见时刷新；清除旧币对状态并丢弃在途旧响应。
  void activate(int? symbolId) {
    stop();
    if (_symbolId != symbolId) value = null;
    _symbolId = symbolId;
    if (symbolId == null || symbolId <= 0) {
      value = null;
      return;
    }
    _active = true;
    _refresh();
  }

  void stop() {
    _active = false;
    ++_generation;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    final symbolId = _symbolId;
    if (!_active || symbolId == null) return;
    try {
      final data = await fetch(symbolId);
      if (!_active || generation != _generation) return;
      if (data == null || data.symbolId != symbolId) {
        throw StateError('Invalid RWA session response');
      }
      value = data;
      // 服务端与手机时钟偏差由 serverTime 校正；Timer 使用相对时长，
      // 不受之后手动调整手机时间影响。到点只重拉，不改写当前 state。
      final elapsed =
          DateTime.now().millisecondsSinceEpoch - data.receivedAtMillis;
      final serverNow = data.serverTime.add(Duration(milliseconds: elapsed));
      final boundary = rwaTradeSessionBoundary(data, serverNow);
      if (boundary != null) {
        _schedule(boundary.difference(serverNow));
      } else if (!data.isHalted) {
        _schedule(rwaSpotSessionRetryDelay);
      }
    } catch (error) {
      if (!_active || generation != _generation) return;
      logger.e('RWA交易时段加载失败 type=${error.runtimeType}');
      // HALTED 无固定周期重试；已有快照保留到重新可见或下一次有效边界。
      final previous = value;
      if (previous?.isHalted == true) {
        final boundary = rwaTradeSessionBoundary(previous!, previous.now());
        if (boundary != null) _schedule(boundary.difference(previous.now()));
      } else {
        _schedule(rwaSpotSessionRetryDelay);
      }
    }
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, () {
      _timer = null;
      _refresh();
    });
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}

/// 只关心收盘和下次开盘边界；停牌也允许在这两种真实边界重拉，无60秒轮询。
DateTime? rwaTradeSessionBoundary(MSXRwaSpotSession data, DateTime now) {
  DateTime? next;
  for (final window in data.sessions) {
    final eligible = data.isHalted
        ? window.session == MSXMarketSession.afterHours ||
            window.session == MSXMarketSession.closed
        : data.state.toUpperCase() == 'CLOSED'
            ? window.session == MSXMarketSession.closed
            : window.session == MSXMarketSession.afterHours;
    if (eligible &&
        window.endAt.isAfter(now) &&
        (next == null || window.endAt.isBefore(next))) {
      next = window.endAt;
    }
  }
  return next;
}
