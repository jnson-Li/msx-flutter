import 'package:dio/dio.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';

class BaseRpcRequest {
  late Dio dio;
  var headers = <String, String>{};
  static BaseRpcRequest? _instance;

  factory BaseRpcRequest() {
    return _instance ?? BaseRpcRequest.internal();
  }

  /// post 发送 api 接口请求
  Future<Response> post({
    required String url,
    Map<String, dynamic>? body,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    bool showNetError = false,
  }) async {
    final response = await dio.post(url,
        data: body,
        options: Options(headers: headers),
        cancelToken: cancelToken);
    return response;
  }

  BaseRpcRequest.internal() {
    var options = BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30));
    dio = Dio(options);
    dio.httpClientAdapter = Http2Adapter(
      ConnectionManager(
          idleTimeout: const Duration(seconds: 100)), // 管理连接复用
    );
  }

}
