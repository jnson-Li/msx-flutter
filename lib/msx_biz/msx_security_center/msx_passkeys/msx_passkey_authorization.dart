/// 串行执行绑定前的安全检查，统一处理请求/验证失败和页面销毁。
class MSXPasskeyAuthorization {
  bool busy = false;

  Future<void> run<T>({
    required bool Function() isActive,
    required Future<T?> Function() fetch,
    required bool Function(T) needsVerification,
    required Future<bool> Function(T) verify,
    required Future<void> Function() register,
    required void Function(Object) onError,
  }) async {
    if (busy || !isActive()) return;
    busy = true;
    // 验证取消或页面离开时终止；所有异步错误留在本次操作内，finally 允许重试。
    try {
      final value = await fetch();
      if (!isActive()) return;
      if (value == null) throw StateError('Missing passkey security context');
      if (needsVerification(value)) {
        final verified = await verify(value);
        if (!isActive() || !verified) return;
      }
      await register();
    } catch (error) {
      if (isActive()) onError(error);
    } finally {
      busy = false;
    }
  }
}
