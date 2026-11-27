import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 仅替换网络和埋点存储；状态解包、会话校验和弹窗仍执行生产代码。
MSXRequest accountStatusClient(dynamic body,
    {int status = 200, List<RequestOptions>? requests,
    void Function(String path, String? topDomain)? onGet}) {
  final dio = Dio()
    ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests?.add(options);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: status,
        data: options.uri.path.endsWith('/region')
            ? {'code': 200, 'data': false}
            : body,
      ));
    }));
  addTearDown(() => dio.close());
  return _WithoutBehaviorStorage(dio, onGet);
}

class _WithoutBehaviorStorage extends MSXRequest {
  _WithoutBehaviorStorage(Dio dio, this.onGet)
      : super.forTesting(dio, host: 'example.invalid');

  final void Function(String path, String? topDomain)? onGet;

  @override
  Future get({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
    dynamic Function(Response<dynamic>)? responseDecoder,
    ResponseType? responseType,
  }) {
    onGet?.call(path, topDomain);
    return super.get(
        path: path,
        routeTemplate: routeTemplate,
        data: data,
        queryParameters: queryParameters,
        headers: headers,
        cancelToken: cancelToken,
        topDomain: topDomain,
        apiErrorHandler: apiErrorHandler,
        showNetError: showNetError,
        isBehaviorTracker: false,
        responseDecoder: responseDecoder,
        responseType: responseType,
      );
  }
}
