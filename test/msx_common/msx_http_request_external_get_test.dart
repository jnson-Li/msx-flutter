import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

void main() {
  // Preserve the existing externalGet entry point while proving the selected Zendesk request never reaches Dio.
  test('suppresses only the Zendesk announcements request before network send',
      () async {
    var sentRequests = 0;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        sentRequests++;
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'articles': <dynamic>[]},
        ));
      }));
    addTearDown(() => dio.close());
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');

    final result = await request.externalGet(
      url: 'https://msx.zendesk.com/api/v2/help_center/zh-cn/'
          'sections/5491827681310/articles.json',
    );

    expect(result, {'articles': <dynamic>[]});
    expect(sentRequests, 0);
  });

  test('continues sending other external GET requests', () async {
    var sentRequests = 0;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        sentRequests++;
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'ok': true},
        ));
      }));
    addTearDown(() => dio.close());
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');

    final result = await request.externalGet(
      url: 'https://msx.zendesk.com/api/v2/help_center/zh-cn/articles.json',
    );

    expect(result, {'ok': true});
    expect(sentRequests, 1);
  });
}
