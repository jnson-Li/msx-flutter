import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

void main() {
  group('MSXJCBizError', () {
    test('MSXJCBizError.other preserves response and responseBody', () {
      final requestOptions = RequestOptions(path: '/ex/message/private/user-letter/group');
      final error = MSXJCBizError.other(
        requestOptions: requestOptions,
        code: '502',
        reason: '502 Bad Gateway',
        response: 'raw response',
        responseBody: {'code': 502, 'msg': 'Bad Gateway'},
      );

      expect(error.code, '502');
      expect(error.type, MSXJCErrorType.other);
      expect(error.message, '502 Bad Gateway');
      expect(error.response, 'raw response');
      expect(error.responseBody, {'code': 502, 'msg': 'Bad Gateway'});

      final map = error.toMap();
      expect(map['code'], '502');
      expect(map['responseBody'], {'code': 502, 'msg': 'Bad Gateway'});
      expect(map['message'], '502 Bad Gateway');
    });

    test('MSXJCBizError.unauthorized preserves responseBody', () {
      final requestOptions = RequestOptions(path: '/ex/test');
      final error = MSXJCBizError.unauthorized(
        requestOptions: requestOptions,
        code: '401',
        reason: 'unauthorized',
        responseBody: {'code': 401, 'msg': 'Unauthorized'},
      );

      expect(error.code, '401');
      expect(error.type, MSXJCErrorType.unauthorized);
      expect(error.responseBody, {'code': 401, 'msg': 'Unauthorized'});
    });
  });
}
