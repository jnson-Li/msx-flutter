import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_model.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 发起申请票据请求，便于测试注入；[apiErrorHandler] 透传给请求层控制统一错误提示。
typedef MSXAgentSsoTicketPoster = Future<dynamic> Function(
  String path, {
  required ApiErrorHandler apiErrorHandler,
});

/// XCard 代理商 H5 免登：向 MSX 平台申请一次性票据。
///
/// 只与 MSX 平台通信并携带平台登录态；三方换票（userLogin）由 H5 中转页完成，
/// App 不持有代理商 access_token。
class MSXAgentSsoRepository {
  MSXAgentSsoRepository({MSXAgentSsoTicketPoster? poster})
      : _poster = poster ?? _defaultPoster;

  static const ticketPath = '/ex/uaa/authorize/agent/sso/ticket';

  final MSXAgentSsoTicketPoster _poster;

  static Future<dynamic> _defaultPoster(
    String path, {
    required ApiErrorHandler apiErrorHandler,
  }) {
    // 契约要求空 JSON body，不由前端指定邮箱、UID、租户或跳转地址。
    return MSXRequest().postJson(
      path: path,
      data: const <String, dynamic>{},
      apiErrorHandler: apiErrorHandler,
    );
  }

  /// 申请票据；失败统一抛出 [MSXAgentSsoException]，由调用方决定提示文案。
  Future<MSXAgentSsoTicket> requestTicket() async {
    dynamic data;
    try {
      data = await _poster(ticketPath, apiErrorHandler: _suppressBizToast);
    } on MSXAgentSsoException {
      rethrow;
    } catch (error) {
      throw MSXAgentSsoException(resolveAgentSsoFailureFromError(error));
    }
    final ticket = MSXAgentSsoTicket.tryParse(data);
    if (ticket == null) {
      // 票据格式或有效期不合法时不得跳转，按服务异常处理。
      throw const MSXAgentSsoException(MSXAgentSsoFailure.serviceUnavailable);
    }
    return ticket;
  }

  /// 业务错误由本模块映射为本地化提示；登录失效仍交给请求层统一处理重新登录。
  static bool _suppressBizToast(MSXJCBizError error) =>
      error.type != MSXJCErrorType.unauthorized;
}

/// 将请求异常归类为免登失败原因。
///
/// 平台以 HTTP 状态区分登录失效（401）、权限拒绝（403）与服务不可用（503），
/// 业务码可能统一为 500，因此先看 HTTP 状态，再按 msg 中的错误码细分。
MSXAgentSsoFailure resolveAgentSsoFailureFromError(Object error) {
  if (error is DioException) {
    return resolveAgentSsoFailure(
      httpStatus: error.response?.statusCode,
      reason: _readMsg(error.response?.data),
    );
  }
  if (error is MSXJCBizError) {
    if (error.type == MSXJCErrorType.unauthorized) {
      return MSXAgentSsoFailure.sessionInvalid;
    }
    return resolveAgentSsoFailure(reason: error.message);
  }
  return MSXAgentSsoFailure.serviceUnavailable;
}

/// 按 HTTP 状态与平台错误码归类；未知情况按服务不可用处理，提示稍后重试。
MSXAgentSsoFailure resolveAgentSsoFailure({int? httpStatus, String? reason}) {
  final code = reason?.trim().toUpperCase() ?? '';
  if (httpStatus == 401 || code == 'SESSION_INVALID') {
    return MSXAgentSsoFailure.sessionInvalid;
  }
  if (code == 'NOT_ELIGIBLE') return MSXAgentSsoFailure.notEligible;
  if (code == 'EMAIL_UNVERIFIED') return MSXAgentSsoFailure.emailUnverified;
  if (code == 'ACCOUNT_FORBIDDEN' || code == 'USER_DISABLED') {
    return MSXAgentSsoFailure.accountRestricted;
  }
  // 平台 JSON 拒绝带有错误码；无错误码的 403（如 Cloudflare 边缘拦截）按服务异常处理。
  if (httpStatus == 403 && code.isNotEmpty) {
    return MSXAgentSsoFailure.accountRestricted;
  }
  return MSXAgentSsoFailure.serviceUnavailable;
}

/// 读取错误响应中的 msg，兼容 Map 与 JSON 字符串；无法解析时返回 null。
String? _readMsg(dynamic data) {
  dynamic body = data;
  if (body is String) {
    try {
      body = jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
  if (body is Map) {
    final msg = body['msg'];
    if (msg is String) return msg;
  }
  return null;
}
