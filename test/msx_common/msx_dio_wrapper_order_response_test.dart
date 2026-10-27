import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

void main() {
  group('MSXDioWrapper order response envelope', () {
    test('code 200 returns a string order ID payload', () {
      final payload = MSXDioWrapper.responseWrapper(
        Response<dynamic>(
          requestOptions: RequestOptions(path: '/trade/order/create'),
          statusCode: 200,
          data: {
            'biz': 'future',
            'code': 200,
            'msg': 'success',
            'msgInfo': null,
            'data': '675523314711933504',
          },
        ),
      );

      expect(payload, '675523314711933504');
    });

    test('code 200 returns a boolean payload without rejecting the envelope',
        () {
      final payload = MSXDioWrapper.responseWrapper(
        Response<dynamic>(
          requestOptions: RequestOptions(path: '/trade/order/create'),
          statusCode: 200,
          data: {
            'biz': 'future',
            'code': 200,
            'msg': 'success',
            'msgInfo': null,
            'data': false,
          },
        ),
      );

      expect(payload, isFalse);
    });
  });
}
