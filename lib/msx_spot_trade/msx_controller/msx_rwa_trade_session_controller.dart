import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// 交易页使用接口下单开关和 state，时间边界仅触发重拉，不在本地推断开市。
class MSXRwaTradeSessionController extends ValueNotifier<MSXRwaSpotSession?> {
  MSXRwaTradeSessionController({
    required this.fetch,
    int Function()? localNowMillis,
  }) : _localNowMillis =
            localNowMillis ?? (() => DateTime.now().millisecondsSinceEpoch),
        super(null);

  final Future<MSXRwaSpotSession?> Function(int symbolId) fetch;
  final int Function() _localNowMillis;
  Timer? _timer;
  int? _symbolId;
  int _generation = 0;
  bool _active = false;
  bool _loading = false;

  bool get loading => _loading;

  void _setLoading(bool loading) {
    if (_loading == loading) return;
    _loading = loading;
    notifyListeners();
  }

  bool get showClosed => value?.state.toUpperCase() == 'CLOSED';

  bool allowsOrder({required bool isMarket}) {
    final state = value?.state.toUpperCase();
    if (state == 'HALTED') return false;
    if (!isMarket) return true;
    // 停牌拦截所有订单；其他状态仅限制市价单。尚无有效快照时也不放开市价。
    return value?.canPlaceOrder == true && state != 'CLOSED';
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
    _setLoading(value == null);
    _refresh();
  }

  void stop() {
    _active = false;
    ++_generation;
    _timer?.cancel();
    _timer = null;
    _setLoading(false);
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
      _setLoading(false);
      if (!_active || generation != _generation) return;
      // 服务端与手机时钟偏差由 serverTime 校正；Timer 使用相对时长，
      // 不受之后手动调整手机时间影响。到点只重拉，不改写当前 state。
      final elapsed = _localNowMillis() - data.receivedAtMillis;
      final serverNow = data.serverTime.add(Duration(milliseconds: elapsed));
      final boundary = rwaTradeSessionBoundary(data, serverNow);
      if (boundary != null) {
        _schedule(boundary.difference(serverNow));
      } else if (!data.isHalted) {
        _schedule(rwaSpotSessionRetryDelay);
      }
    } catch (error) {
      if (!_active || generation != _generation) return;
      _setLoading(false);
      logger.e('RWA交易时段加载失败 type=${error.runtimeType}');
      // HALTED 无固定周期重试；已有快照保留到重新可见或下一次有效边界。
      final previous = value;
      if (previous?.isHalted == true) {
        final now = previous!.now(_localNowMillis());
        final boundary = rwaTradeSessionBoundary(previous, now);
        if (boundary != null) _schedule(boundary.difference(now));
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

/// 正常状态在每个时段结束时重拉，使标签覆盖盘前/盘中/盘后切换；
/// 停牌仍只在收盘和下次开盘边界重拉，保留既有无固定轮询的限制行为。
DateTime? rwaTradeSessionBoundary(MSXRwaSpotSession data, DateTime now) {
  DateTime? next;
  for (final window in data.sessions) {
    final eligible = data.isHalted
        ? window.session == MSXMarketSession.afterHours ||
            window.session == MSXMarketSession.closed
        : true;
    if (eligible &&
        window.endAt.isAfter(now) &&
        (next == null || window.endAt.isBefore(next))) {
      next = window.endAt;
    }
  }
  return next;
}
