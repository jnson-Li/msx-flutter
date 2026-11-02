import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';

/// 拉取三大指数概览，并把 index_ticker 叠到对应代码上。
/// 重复刷新时丢弃旧快照；页面销毁后不再通知。
class MSXQuotaIndexController extends ChangeNotifier {
  MSXQuotaIndexController({
    required MSXQuotaIndexSource source,
    MSXQuotaIndexSocket? socket,
    this.onError,
  })  : _source = source,
        _socket = socket ?? const MSXQuotaIndexNoopSocket();

  final MSXQuotaIndexSource _source;
  final MSXQuotaIndexSocket _socket;
  final MSXQuotaIndexErrorReporter? onError;

  List<MSXQuotaIndexQuote?> quotes =
      List<MSXQuotaIndexQuote?>.filled(msxQuotaIndexSymbols.length, null);
  bool loading = true;
  bool failed = false;

  int _ticket = 0;
  bool _closed = false;
  bool _started = false;
  StreamSubscription<MSXQuotaIndexTick>? _ticks;

  /// 先听推送再拉概览，避免首包落在订阅之前。
  void start() {
    if (_closed) {
      return;
    }
    if (!_started) {
      _started = true;
      _ticks = _socket.ticks.listen(
        _onTick,
        onError: (Object error, StackTrace stackTrace) {
          if (_closed) {
            return;
          }
          onError?.call(
            '三大指数行情推送失败 type=${error.runtimeType}',
            stackTrace,
          );
        },
      );
      unawaited(_socket.start().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          if (_closed) {
            return;
          }
          onError?.call(
            '三大指数行情连接失败 type=${error.runtimeType}',
            stackTrace,
          );
        },
      ));
    }
    unawaited(reload());
  }

  Future<void> reload() async {
    final ticket = ++_ticket;
    final waiting = quotes.every((quote) => quote == null);
    if (waiting) {
      loading = true;
      failed = false;
      _publish();
    }
    try {
      final overview = await _source.fetchOverview();
      if (!_isCurrent(ticket)) {
        return;
      }
      // 推送更晚时留报价，并把比这次快照更晚的点接到走势后面。名称仍用概览。
      final snapshot = msxQuotaIndexPlace(overview);
      quotes = [
        for (var i = 0; i < msxQuotaIndexSymbols.length; i++)
          msxQuotaIndexPreferSnapshot(quotes[i], snapshot[i]),
      ];
      failed = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(ticket)) {
        return;
      }
      // 已经展示过的报价留在卡片上，只有一张都没有时才算失败。
      final hasPrice = quotes.any((quote) => quote?.price != null);
      failed = !hasPrice;
      onError?.call('三大指数加载失败 type=${error.runtimeType}', stackTrace);
    } finally {
      if (_isCurrent(ticket)) {
        loading = false;
        _publish();
      }
    }
  }

  void _onTick(MSXQuotaIndexTick tick) {
    if (_closed) {
      return;
    }
    final index = msxQuotaIndexSymbols.indexOf(tick.symbol);
    if (index < 0) {
      return;
    }
    final current = quotes[index];
    final merged = msxQuotaIndexMergeTick(current, tick);
    if (identical(merged, current)) {
      return;
    }
    final next = List<MSXQuotaIndexQuote?>.of(quotes);
    next[index] = merged;
    final visibleChanged = !_sameVisible(current, merged);
    quotes = next;
    if (merged.price != null) {
      failed = false;
    }
    // 同一报价重复推送只推进时间，不刷新总览里的其他模块。
    if (visibleChanged) {
      _publish();
    }
  }

  bool _sameVisible(MSXQuotaIndexQuote? current, MSXQuotaIndexQuote next) {
    if (current == null) {
      return false;
    }
    return current.name == next.name &&
        current.price == next.price &&
        current.changePercent == next.changePercent &&
        listEquals(current.spark, next.spark);
  }

  bool _isCurrent(int ticket) => !_closed && ticket == _ticket;

  void _publish() {
    if (_closed) {
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _ticket++;
    _ticks?.cancel();
    unawaited(_socket.stop().then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        onError?.call(
          '三大指数行情关闭失败 type=${error.runtimeType}',
          stackTrace,
        );
      },
    ));
    super.dispose();
  }
}
