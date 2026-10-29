/// 邀请返佣用户信息请求凭证：记录发起时的请求代次和登录身份
class MSXInvitationProfileRequestTicket {
  final int generation;
  final String identity;

  const MSXInvitationProfileRequestTicket._(this.generation, this.identity);
}

/// 邀请返佣用户信息请求守卫
///
/// 防止旧请求结果覆盖当前状态：退出登录时作废所有未完成请求；
/// 响应返回时，仅接受最新一次请求，且当前登录身份与发起时一致的结果。
class MSXInvitationProfileRequestGuard {
  int _generation = 0;

  /// 发起请求时调用，identity 为发起时的登录身份
  MSXInvitationProfileRequestTicket begin(String identity) {
    _generation++;
    return MSXInvitationProfileRequestTicket._(_generation, identity);
  }

  /// 退出登录等场景调用，作废所有未完成请求
  void invalidate() {
    _generation++;
  }

  /// 响应返回时调用，currentIdentity 为当前登录身份（未登录为 null）
  bool accepts(
      MSXInvitationProfileRequestTicket ticket, String? currentIdentity) {
    return ticket.generation == _generation &&
        currentIdentity != null &&
        currentIdentity.isNotEmpty &&
        ticket.identity == currentIdentity;
  }
}
