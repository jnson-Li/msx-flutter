/// 同页所有委托共用提交锁；锁必须在异步时段校验之前获取。
class MSXFuturesFollowUpSubmissionGuard {
  bool _busy = false;

  Future<void> run({
    required Future<bool> Function() canSubmit,
    required Future<void> Function() submit,
  }) async {
    if (_busy) return;
    _busy = true;
    // 校验失败、生命周期失效、同步/异步异常均释放锁，允许之后重新操作。
    try {
      if (!await canSubmit()) return;
      await submit();
    } finally {
      _busy = false;
    }
  }
}
