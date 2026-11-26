/// 同一时刻只执行一次任务。
///
/// 执行期间又来的请求只保留最后一次，当前这次结束后再跑。
/// 首页行情推送和配置回包会在短时间内连续触发全量排序，中间结果不需要上屏。
class MSXLatestWorkCoalescer {
  bool _running = false;
  bool _pending = false;
  Future<void> Function()? _latest;

  void schedule(Future<void> Function() work) {
    _latest = work;
    if (_running) {
      _pending = true;
      return;
    }
    _running = true;
    _drain();
  }

  void _drain() {
    final work = _latest;
    if (work == null) {
      _running = false;
      _pending = false;
      return;
    }
    _pending = false;
    // 同步抛错也要走完成回调，否则 _running 会一直为 true，后面的任务不再执行。
    Future.sync(work).whenComplete(() {
      if (_pending && _latest != null) {
        _drain();
        return;
      }
      _running = false;
    });
  }

  /// 丢掉还没开始的那次。正在执行的任务不会被中断。
  void cancel() {
    _pending = false;
    _latest = null;
  }
}
