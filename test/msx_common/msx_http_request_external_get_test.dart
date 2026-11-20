import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

void main() {
  test('continues sending other external GET requests', () async {
    final requestedUris = <Uri>[];
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requestedUris.add(options.uri);
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'ok': true},
        ));
      }));
    addTearDown(() => dio.close());
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');

    final result = await request.externalGet(
      url: 'https://public.example.com/news.json',
    );

    expect(result, {'ok': true});
    expect(requestedUris, [Uri.parse('https://public.example.com/news.json')]);
  });
}
