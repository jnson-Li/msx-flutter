import 'package:dio/dio.dart';
import 'package:flutter_mana/src/plugins/mana_dio/dio_list_view.dart';
import 'package:flutter_test/flutter_test.dart';

Response responseAt(DateTime time, String path) {
  return Response(
    requestOptions: RequestOptions(
      path: path,
      extra: {'manaDioRequestStartTime': time},
    ),
  );
}

Response responseWithStatus(int? statusCode, {dynamic data}) {
  return Response(
    requestOptions: RequestOptions(path: '/api/test'),
    statusCode: statusCode,
    data: data,
  );
}

void main() {
  final older = DateTime(2026, 1, 1, 10);
  final newer = DateTime(2026, 1, 1, 11);

  test('Dio 网络检查器默认按请求时间升序排列', () {
    final sorted = sortManaDioResponses(
      [responseAt(newer, '/new'), responseAt(older, '/old')],
      ascending: true,
    );

    expect(sorted.map((response) => response.requestOptions.path), [
      '/old',
      '/new',
    ]);
  });

  test('Dio 网络检查器支持按请求时间降序排列', () {
    final sorted = sortManaDioResponses(
      [responseAt(older, '/old'), responseAt(newer, '/new')],
      ascending: false,
    );

    expect(sorted.map((response) => response.requestOptions.path), [
      '/new',
      '/old',
    ]);
  });

  test('Dio 网络检查器 path 搜索忽略大小写', () {
    expect(
      matchesManaDioPathFilter(
        'https://example.com/API/Futures/Position',
        '/api/futures',
      ),
      isTrue,
    );
    expect(
      matchesManaDioPathFilter(
        'https://example.com/API/Futures/Position',
        '/api/orders',
      ),
      isFalse,
    );
  });

  test('Dio 网络检查器 Error 分类识别 HTTP 状态错误', () {
    expect(isManaDioErrorResponse(responseWithStatus(200)), isFalse);
    expect(isManaDioErrorResponse(responseWithStatus(400)), isTrue);
    expect(isManaDioErrorResponse(responseWithStatus(500)), isTrue);
    expect(isManaDioErrorResponse(responseWithStatus(null)), isTrue);
  });

  test('Dio 网络检查器 Error 分类识别 HTTP 200 中的业务错误码', () {
    expect(
      isManaDioErrorResponse(
        responseWithStatus(200, data: {'code': 502, 'msg': 'System error.'}),
      ),
      isTrue,
    );
    expect(
      isManaDioErrorResponse(responseWithStatus(200, data: {'code': 0})),
      isFalse,
    );
    expect(
      isManaDioErrorResponse(responseWithStatus(200, data: {'code': 200})),
      isFalse,
    );
    expect(
      isManaDioErrorResponse(responseWithStatus(200, data: {'rc': 0})),
      isFalse,
    );
  });
}
