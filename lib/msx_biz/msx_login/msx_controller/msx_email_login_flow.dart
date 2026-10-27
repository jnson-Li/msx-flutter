/// 页面独立的邮箱登录状态，不持有 Token；认证成功后的会话仍由原登录链路管理。
class MSXEmailLoginFlow {
  MSXEmailLoginFlow({
    required this.hasPassword,
    required this.verify,
    required this.authenticate,
    required this.onChanged,
  });

  final Future<bool> Function(String email) hasPassword;
  final Future<MSXLoginChallenge?> Function() verify;
  final Future<void> Function(
      String email, String? password, String? certificate) authenticate;
  final void Function() onChanged;

  String email = '';
  String password = '';
  bool emailValid = false;
  bool passwordStep = false;
  bool busy = false;
  bool _disposed = false;
  int _revision = 0;

  bool get canSubmit =>
      !busy &&
      emailValid &&
      email.isNotEmpty &&
      (!passwordStep || password.isNotEmpty);

  void updateEmail(String value, {required bool valid}) {
    if (_disposed || busy) return;
    email = value;
    emailValid = valid;
    password = '';
    passwordStep = false;
    _revision++;
    onChanged();
  }

  void backToEmail() {
    if (_disposed || busy) return;
    passwordStep = false;
    password = '';
    _revision++;
    onChanged();
  }

  // 下一步只检查密码状态；有密码时等待用户明确点击登录才调用极验。
  // 没有设置密码的既有账户继续沿用极验 + 2FA，不伪造或跳过认证结果。
  Future<void> submit() async {
    if (_disposed || !canSubmit) return;
    busy = true;
    final revision = _revision;
    final account = email;
    final secret = password;
    onChanged();
    try {
      if (!passwordStep) {
        final needsPassword = await hasPassword(account);
        if (_disposed || revision != _revision) return;
        if (needsPassword) {
          passwordStep = true;
          return;
        }
      }
      final challenge = await verify();
      if (_disposed || revision != _revision || challenge == null) return;
      await authenticate(
          account, passwordStep ? secret : null, challenge.certificate);
    } finally {
      busy = false;
      if (!_disposed) onChanged();
    }
  }

  void dispose() {
    _disposed = true;
    _revision++;
    email = '';
    password = '';
  }
}

/// 非 null 才允许继续；certificate 为空仅表示后端明确关闭了极验。
class MSXLoginChallenge {
  const MSXLoginChallenge({this.certificate});
  final String? certificate;
}
