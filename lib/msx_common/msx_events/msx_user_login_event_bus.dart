class MSXUserLoginStatusEvent {
  final bool isLogin;
  final bool? toLoginPage;

  /// 退出登录时应用根节点是否重置路由栈回首页并复位登录页防重标记；
  /// 默认 true 保持既有行为，认证流内后台确认旧会话失效时传 false 以保留当前登录页与底层 H5。
  final bool resetRoute;

  MSXUserLoginStatusEvent({
    required this.isLogin,
    this.toLoginPage,
    this.resetRoute = true,
  });
}
