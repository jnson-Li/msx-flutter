/// XCard 代理商 H5 免登相关的数据模型与校验规则。
///
/// 票据是一次性凭据：只在内存中短暂持有并立即用于跳转，不缓存、不打印日志。
library;

/// 申请免登票据失败的原因，按平台接口的 HTTP 状态与错误码归类。
enum MSXAgentSsoFailure {
  /// 平台登录失效（HTTP 401），请求层已统一处理重新登录，调用方无需再提示。
  sessionInvalid,

  /// 已确认无有效代理商资格（HTTP 403 NOT_ELIGIBLE）。
  notEligible,

  /// 邮箱未验证（HTTP 403 EMAIL_UNVERIFIED）。
  emailUnverified,

  /// 账户被禁用或禁止访问（HTTP 403 ACCOUNT_FORBIDDEN / USER_DISABLED 等）。
  accountRestricted,

  /// 功能关闭、依赖不可用、网络异常或返回数据不合法，可稍后重试。
  serviceUnavailable,
}

/// 申请免登票据失败时抛出的业务异常，只携带失败分类，不携带任何凭据。
class MSXAgentSsoException implements Exception {
  const MSXAgentSsoException(this.failure);

  final MSXAgentSsoFailure failure;

  @override
  String toString() => 'MSXAgentSsoException(${failure.name})';
}

/// 平台签发的一次性免登票据。
class MSXAgentSsoTicket {
  const MSXAgentSsoTicket({
    required this.ticket,
    required this.expiresIn,
    this.redirect,
  });

  /// 32 位十六进制票据，只能消费一次。
  final String ticket;

  /// 有效期（秒），平台约定范围 1–60。
  final int expiresIn;

  /// 服务端裁定的 H5 落地相对路径；不合法时为 null，由 H5 使用票内裁定值。
  final String? redirect;

  static final RegExp _ticketPattern = RegExp(r'^[0-9a-fA-F]{32}$');

  /// 仅允许站内相对路径，且不含 `__` 以免命中 WebView 的占位符替换（如 `__token__`）。
  static final RegExp _redirectPattern = RegExp(r'^/(?!/)[A-Za-z0-9._~\-/]*$');

  /// 解析接口 data；票据或有效期不合法时返回 null，调用方按服务异常处理且不得跳转。
  static MSXAgentSsoTicket? tryParse(dynamic data) {
    if (data is! Map) return null;
    final ticket = data['ticket'];
    if (ticket is! String || !_ticketPattern.hasMatch(ticket)) return null;
    final expiresIn = _parseExpiresIn(data['expiresIn']);
    if (expiresIn == null || expiresIn < 1 || expiresIn > 60) return null;
    return MSXAgentSsoTicket(
      ticket: ticket,
      expiresIn: expiresIn,
      redirect: sanitizeRedirect(data['redirect']),
    );
  }

  /// 校验落地路径：必须以单个 `/` 开头，禁止协议、主机、反斜杠、查询串和控制字符。
  static String? sanitizeRedirect(dynamic value) {
    if (value is! String) return null;
    if (!_redirectPattern.hasMatch(value) || value.contains('__')) return null;
    return value;
  }

  static int? _parseExpiresIn(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}
