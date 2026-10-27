/// 并发读取配置时共享正在执行的请求，避免后来的调用提前读到空缓存。
class MSXMarketConfigLoadGate {
  Future<void>? _pending;

  Future<void> run(Future<void> Function() load) {
    final pending = _pending;
    if (pending != null) return pending;
    final future = Future<void>.sync(load).whenComplete(() => _pending = null);
    _pending = future;
    return future;
  }
}
