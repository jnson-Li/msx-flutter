/// RWA 业务入口统一校验。界面、登录导航及账户请求由调用方注入，便于隔离外部依赖。
class MSXRwaFuturesAccountAccess {
  MSXRwaFuturesAccountAccess({
    required this.currentAccount,
    required this.isActive,
    required this.requestLogin,
    required this.loadIsOpen,
    required this.showOpening,
    required this.updateOpenState,
    required this.onError,
    this.onStatusUnavailable,
  });

  final String? Function() currentAccount;
  final bool Function() isActive;
  final void Function() requestLogin;
  final Future<bool?> Function() loadIsOpen;
  final Future<bool> Function() showOpening;
  final void Function(bool) updateOpenState;
  final void Function(Object) onError;
  // 仅处理状态查询的未知结果或异常，不替代开户表单自身的失败反馈。
  final void Function(Object?)? onStatusUnavailable;

  Future<bool> ensure() async {
    if (!isActive()) return false;
    final account = currentAccount();
    if (account == null) {
      requestLogin();
      return false;
    }
    bool isCurrent() => isActive() && currentAccount() == account;

    // 查询与开户期间使用同一登录会话；离页、退出或换号后不放行原业务。
    // 状态查询由调用方提供，只有明确已开户或完成开户表单才放行。
    var queryingStatus = true;
    try {
      final opened = await loadIsOpen();
      queryingStatus = false;
      if (!isCurrent()) return false;
      if (opened == null) {
        onStatusUnavailable?.call(null);
        return false;
      }
      updateOpenState(opened);
      if (opened) return true;
      final completed = await showOpening();
      if (!isCurrent() || !completed) return false;
      updateOpenState(true);
      return true;
    } catch (error) {
      if (isCurrent()) {
        if (queryingStatus && onStatusUnavailable != null) {
          onStatusUnavailable!(error);
        } else {
          onError(error);
        }
      }
      return false;
    }
  }
}
