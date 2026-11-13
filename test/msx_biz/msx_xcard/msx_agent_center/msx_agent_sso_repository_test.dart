import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

const _validTicket = '0123456789abcdef0123456789abcdef';

DioException _httpError(int status, dynamic body) {
  final options = RequestOptions(path: MSXAgentSsoRepository.ticketPath);
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  group('resolveAgentSsoFailureFromError：按 HTTP 状态和错误码归类', () {
    test('HTTP 401 为登录失效（业务码为 500 也以 HTTP 为准）', () {
      expect(
        resolveAgentSsoFailureFromError(
            _httpError(401, {'code': 500, 'msg': 'SESSION_INVALID'})),
        MSXAgentSsoFailure.sessionInvalid,
      );
    });

    test('HTTP 403 按错误码区分资格、邮箱与账户限制', () {
      expect(
          resolveAgentSsoFailureFromError(
              _httpError(403, {'code': 500, 'msg': 'NOT_ELIGIBLE'})),
          MSXAgentSsoFailure.notEligible);
      expect(
          resolveAgentSsoFailureFromError(
              _httpError(403, {'code': 500, 'msg': 'EMAIL_UNVERIFIED'})),
          MSXAgentSsoFailure.emailUnverified);
      expect(
          resolveAgentSsoFailureFromError(
              _httpError(403, {'code': 500, 'msg': 'USER_DISABLED'})),
          MSXAgentSsoFailure.accountRestricted);
      expect(
          resolveAgentSsoFailureFromError(
              _httpError(403, '{"code":500,"msg":"ACCOUNT_FORBIDDEN"}')),
          MSXAgentSsoFailure.accountRestricted);
    });

    test('无错误码的 403（边缘拦截纯文本）按服务异常处理', () {
      expect(
          resolveAgentSsoFailureFromError(_httpError(403, 'error code: 1010')),
          MSXAgentSsoFailure.serviceUnavailable);
    });

    test('HTTP 503 及网络异常为服务不可用', () {
      for (final msg in [
        'DISABLED',
        'UPSTREAM_UNAVAILABLE',
        'INVALID_TICKET'
      ]) {
        expect(
            resolveAgentSsoFailureFromError(
                _httpError(503, {'code': 500, 'msg': msg})),
            MSXAgentSsoFailure.serviceUnavailable,
            reason: msg);
      }
      expect(
        resolveAgentSsoFailureFromError(DioException(
            requestOptions: RequestOptions(path: '/'),
            type: DioExceptionType.connectionTimeout)),
        MSXAgentSsoFailure.serviceUnavailable,
      );
      expect(resolveAgentSsoFailureFromError(StateError('x')),
          MSXAgentSsoFailure.serviceUnavailable);
    });

    test('HTTP 200 的业务错误按 msg 归类，未授权仍为登录失效', () {
      final options = RequestOptions(path: '/');
      expect(
        resolveAgentSsoFailureFromError(MSXJCBizError.jc3(
            requestOptions: options,
            responseBody: null,
            code: '500',
            ma: const [],
            reason: 'NOT_ELIGIBLE')),
        MSXAgentSsoFailure.notEligible,
      );
      expect(
        resolveAgentSsoFailureFromError(MSXJCBizError.unauthorized(
            requestOptions: options, code: '401', reason: 'unauthorized')),
        MSXAgentSsoFailure.sessionInvalid,
      );
    });
  });

  group('MSXAgentSsoRepository.requestTicket', () {
    test('请求票据接口并解析合法响应', () async {
      String? requestedPath;
      final repo = MSXAgentSsoRepository(
        poster: (path, {required apiErrorHandler}) async {
          requestedPath = path;
          return {
            'ticket': _validTicket,
            'expiresIn': 60,
            'redirect': '/pages/index/index'
          };
        },
      );
      final ticket = await repo.requestTicket();
      expect(requestedPath, '/ex/uaa/authorize/agent/sso/ticket');
      expect(ticket.ticket, _validTicket);
      expect(ticket.redirect, '/pages/index/index');
    });

    test('响应票据不合法时抛出服务异常，不返回可跳转的票据', () async {
      final repo = MSXAgentSsoRepository(
        poster: (path, {required apiErrorHandler}) async =>
            {'ticket': 'bad', 'expiresIn': 60},
      );
      await expectLater(
        repo.requestTicket(),
        throwsA(isA<MSXAgentSsoException>().having((e) => e.failure, 'failure',
            MSXAgentSsoFailure.serviceUnavailable)),
      );
    });

    test('请求异常转换为对应失败原因', () async {
      final repo = MSXAgentSsoRepository(
        poster: (path, {required apiErrorHandler}) async =>
            throw _httpError(403, {'code': 500, 'msg': 'NOT_ELIGIBLE'}),
      );
      await expectLater(
        repo.requestTicket(),
        throwsA(isA<MSXAgentSsoException>().having(
            (e) => e.failure, 'failure', MSXAgentSsoFailure.notEligible)),
      );
    });

    test('业务错误不走统一 toast，登录失效仍交给请求层处理', () async {
      late ApiErrorHandler handler;
      final repo = MSXAgentSsoRepository(
        poster: (path, {required apiErrorHandler}) async {
          handler = apiErrorHandler;
          return {'ticket': _validTicket, 'expiresIn': 60};
        },
      );
      await repo.requestTicket();
      final options = RequestOptions(path: '/');
      expect(
        handler(MSXJCBizError.jc3(
            requestOptions: options,
            responseBody: null,
            code: '500',
            ma: const [],
            reason: 'NOT_ELIGIBLE')),
        isTrue,
      );
      expect(
        handler(MSXJCBizError.unauthorized(
            requestOptions: options, code: '401', reason: 'unauthorized')),
        isFalse,
      );
    });
  });
}
