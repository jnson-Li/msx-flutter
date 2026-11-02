import 'package:flutter/foundation.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';

typedef MSXQuotaMacroErrorReporter = void Function(
  String message,
  StackTrace stackTrace,
);

/// 拉取精选宏观。重复刷新时丢弃旧结果，页面销毁后不再通知。
class MSXQuotaMacroController extends ChangeNotifier {
  MSXQuotaMacroController({
    required MSXQuotaMacroSource source,
    this.onError,
  }) : _source = source;

  final MSXQuotaMacroSource _source;
  final MSXQuotaMacroErrorReporter? onError;

  MSXQuotaMacroGroup? group;
  bool loading = true;
  bool failed = false;

  int _ticket = 0;
  bool _closed = false;

  Future<void> reload() async {
    final ticket = ++_ticket;
    loading = true;
    failed = false;
    _publish();
    try {
      final value = await _source.fetchFeatured();
      if (!_isCurrent(ticket)) {
        return;
      }
      group = value;
      failed = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(ticket)) {
        return;
      }
      group = null;
      failed = true;
      onError?.call('宏观数据加载失败 type=${error.runtimeType}', stackTrace);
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
