/// 「我的卡券」的 RWA 开户查询，按登录会话合并请求并短暂复用已开户结果。
class MSXRwaCouponAccountStatus {
  MSXRwaCouponAccountStatus({
    required int? Function() currentSession,
    DateTime Function()? now,
  })  : _currentSession = currentSession,
        _now = now ?? DateTime.now;

  static const _validFor = Duration(seconds: 15);

  final int? Function() _currentSession;
  final DateTime Function() _now;
  int? _session;
  DateTime? _openedUntil;
  Future<bool?>? _pending;

  Future<bool?> load(Future<bool?> Function() fetch) async {
    final session = _currentSession();
    if (_session != session) {
      _session = session;
      _openedUntil = null;
      _pending = null;
    }
    if (session == null) return null;

    final openedUntil = _openedUntil;
    if (openedUntil != null && _now().isBefore(openedUntil)) return true;
    _openedUntil = null;
    final pending = _pending;
    if (pending != null) return pending;

    final result = _fetchForSession(session, fetch);
    _pending = result;
    try {
      return await result;
    } finally {
      if (identical(_pending, result)) _pending = null;
    }
  }

  Future<bool?> _fetchForSession(
    int session,
    Future<bool?> Function() fetch,
  ) async {
    final opened = await fetch();
    if (_currentSession() != session) return null;
    if (opened == true) {
      _openedUntil = _now().add(_validFor);
    }
    return opened;
  }
}
