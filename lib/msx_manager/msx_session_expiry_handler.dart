import 'dart:async';

/// 会话失效（接口 401）的统一处理。
///
/// 手动退出登录会广播 `MSXUserLoginStatusEvent(isLogin: false)`，首页余额卡、钱包总览、
/// XCard、合约页等订阅者依赖该事件清理账号数据。此前 401 路径只清本地登录信息并跳登录页，
/// 不广播事件，导致这些页面残留旧账号数据。本类把 401 收口成与手动退出一致的清理流程。
///
/// 所有外部依赖通过构造参数注入，便于在不依赖 MMKV、Intercom、WebView 等原生插件的
/// 单测中验证行为；生产默认值在 `MSXDioWrapper` 中装配。
class MSXSessionExpiryHandler {
  MSXSessionExpiryHandler({
    required this.hasActiveSession,
    required this.isAuthFlowActive,
    required this.endRequestSession,
    required this.clearLocalAuth,
    required this.clearUserInfo,
    required this.resetCountryPopTime,
    required this.publishLoggedOut,
    required this.pushToLogin,
    required this.hasLoginPage,
    required this.markLoginPage,
    this.publishSilentLoggedOut,
    this.onCleanupError,
  });

  /// 请求层当前是否持有有效登录 Token。
  final bool Function() hasActiveSession;

  /// 是否处于登录或找回密码等认证流程内（流程内的临时 Token 失效不应打断流程）。
  final bool Function() isAuthFlowActive;

  /// 同步结束请求层会话（置空请求使用的用户信息），后续并发请求不再携带旧 Token。
  final void Function() endRequestSession;

  final FutureOr<void> Function() clearLocalAuth;
  final FutureOr<void> Function() clearUserInfo;
  final FutureOr<void> Function() resetCountryPopTime;

  /// 广播登出事件并请求跳转登录页（订阅者清理账号数据，应用根节点统一导航）。
  final void Function() publishLoggedOut;

  /// 登录入口后台探测确认 401 时广播登出事件（不拉起登录页）；
  /// 入参 `resetRoute` 指示应用根节点是否回首页（处于认证流时为 false，离开认证流时为 true）。
  final void Function(bool resetRoute)? publishSilentLoggedOut;

  final void Function() pushToLogin;
  final bool Function() hasLoginPage;
  final void Function() markLoginPage;

  /// 清理步骤失败时的上报入口；失败不得中断后续步骤，也不得向上抛出。
  final void Function(String step, Object error)? onCleanupError;

  /// 已为当前会话广播过失效事件。新的登录会话建立后在下一次 [handle] 时复位。
  bool _expiryPublished = false;

  /// 处理一次 401。可被并发调用，同一会话只广播一次登出事件。
  void handle() {
    final active = hasActiveSession();
    final inAuthFlow = isAuthFlowActive();
    if (active) {
      // 重新登录后 Token 已恢复，视为新会话，允许再次广播。
      _expiryPublished = false;
    } else if (_expiryPublished) {
      // 同一次失效引发的并发 401：清理和跳转已由首个请求负责，直接丢弃。
      return;
    }

    // 先同步结束请求会话，使并发请求立即停止使用失效 Token。
    _run('endRequestSession', endRequestSession);
    _run('resetCountryPopTime', resetCountryPopTime);

    if (active && !inAuthFlow) {
      // 已登录会话失效：本地清理 + 广播事件，由订阅者和应用根节点完成数据清理与跳转。
      _run('clearLocalAuth', clearLocalAuth);
      _run('clearUserInfo', clearUserInfo);
      _expiryPublished = true;
      _run('publishLoggedOut', publishLoggedOut);
      return;
    }

    // 无有效会话或处于认证流程：不广播事件（避免 go('/') 打断登录流程），
    // 保持原行为：清理本地信息，并在无登录页且不在认证流程时跳转登录页一次。
    _run('clearLocalAuth', clearLocalAuth);
    _run('clearUserInfo', clearUserInfo);
    if (!hasLoginPage() && !inAuthFlow) {
      _run('pushToLogin', pushToLogin);
      markLoginPage();
    }
  }

  /// 处理经由非主请求链（如 H5 跳登录页时的服务端探测）确认的 401 会话失效：
  /// 统一清理本地会话与 WebView 存储、标记当前失效已广播以防迟到 401 重复弹登录页，
  /// 并向业务订阅者广播登出事件；若仍在认证流内则不重置路由栈，离开认证流则回首页但不重弹登录页。
  void handleConfirmedExpiryWithoutLoginPush() {
    final inAuthFlow = isAuthFlowActive();
    _run('endRequestSession', endRequestSession);
    _run('resetCountryPopTime', resetCountryPopTime);
    _run('clearLocalAuth', clearLocalAuth);
    _run('clearUserInfo', clearUserInfo);
    _expiryPublished = true;
    final publisher = publishSilentLoggedOut;
    if (publisher != null) {
      _run('publishSilentLoggedOut', () => publisher(!inAuthFlow));
    }
  }

  // 每个清理步骤独立执行：同步或异步失败都只上报，不影响后续步骤和事件广播。
  void _run(String step, FutureOr<void> Function() action) {
    try {
      final result = action();
      if (result is Future<void>) {
        unawaited(result.catchError((Object error) {
          onCleanupError?.call(step, error);
        }));
      }
    } catch (error) {
      onCleanupError?.call(step, error);
    }
  }
}
