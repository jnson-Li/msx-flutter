import 'package:flutter/foundation.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';

/// 拉取美股总览的三大指数。重复刷新时丢弃旧快照，页面销毁后不再通知。
class MSXQuotaIndexController extends ChangeNotifier {
  MSXQuotaIndexController({
    required MSXQuotaIndexSource source,
    this.onError,
  }) : _source = source;

  final MSXQuotaIndexSource _source;
  final MSXQuotaIndexErrorReporter? onError;

  List<MSXQuotaIndexQuote?> quotes =
      List<MSXQuotaIndexQuote?>.filled(msxQuotaIndexSymbols.length, null);
  bool loading = true;
  bool failed = false;

  int _ticket = 0;
  bool _closed = false;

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
      quotes = msxQuotaIndexPlace(overview);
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
    super.dispose();
  }
}
