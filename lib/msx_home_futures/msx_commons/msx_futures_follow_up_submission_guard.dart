/// 同页所有委托共用提交锁；锁必须在异步时段校验之前获取。
class MSXFuturesFollowUpSubmissionGuard {
  bool _busy = false;

  Future<void> run({
    required Future<bool> Function() canSubmit,
    required Future<void> Function() submit,
  }) => runAction(() async {
    if (await canSubmit()) await submit();
  });

  /// 主下单入口从确认前锁到请求结束，并在异步步骤后核对当前会话。
  Future<void> runOrder({
    required Future<bool> Function() confirm,
    required Future<bool> Function() preflight,
    required bool Function() isCurrent,
    required Future<void> Function() submit,
  }) => runAction(() async {
    if (!isCurrent() || !await confirm() || !isCurrent()) return;
    if (await preflight() && isCurrent()) await submit();
  });

  Future<void> runAction(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    // 校验失败、生命周期失效、同步/异步异常均释放锁，允许之后重新操作。
    try {
      await action();
    } finally {
      _busy = false;
    }
  }
}
