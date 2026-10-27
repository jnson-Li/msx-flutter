import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_content.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_financial.dart';

typedef MSXRwaFinancialErrorReporter = void Function(
  String message,
  StackTrace stackTrace,
);

/// 拉取一只 RWA 标的最新财务报表。切换交易对后丢弃慢返回，避免旧标的覆盖新标的。
class MSXRwaFinancialController extends ChangeNotifier {
  MSXRwaFinancialController({
    required MSXRwaFinancialSource source,
    required this.market,
    required String symbol,
    this.onError,
  })  : _source = source,
        symbol = symbol.trim();

  final MSXRwaFinancialSource _source;
  final MSXRwaFinancialErrorReporter? onError;

  MSXRwaContentMarket market;
  String symbol;

  MSXRwaFinancialLatest? latest;
  bool loading = true;
  bool failed = false;

  int _ticket = 0;
  bool _closed = false;

  /// 交易对或市场变了才重拉。相同目标不重复请求。
  void updateTarget({
    required MSXRwaContentMarket market,
    required String symbol,
  }) {
    final nextSymbol = symbol.trim();
    if (this.market == market && this.symbol == nextSymbol) {
      return;
    }
    this.market = market;
    this.symbol = nextSymbol;
    unawaited(reload());
  }

  /// 清空上一只标的后再请求。进行中的旧请求会被序号丢弃。
  Future<void> reload() async {
    final ticket = ++_ticket;
    latest = null;
    failed = false;
    loading = true;
    _publish();
    if (symbol.isEmpty) {
      latest = const MSXRwaFinancialLatest();
      _finish(ticket);
      return;
    }
    try {
      final value = await _source.fetchLatest(market: market, symbol: symbol);
      if (!_isCurrent(ticket)) {
        return;
      }
      latest = value;
      failed = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(ticket)) {
        return;
      }
      latest = null;
      failed = true;
      onError?.call(
        'RWA财务数据失败 market=${market.name} symbol=$symbol type=${error.runtimeType}',
        stackTrace,
      );
    } finally {
      _finish(ticket);
    }
  }

  void _finish(int ticket) {
    if (!_isCurrent(ticket)) {
      return;
    }
    loading = false;
    _publish();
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
