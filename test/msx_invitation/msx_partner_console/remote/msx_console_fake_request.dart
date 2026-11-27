import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 一次请求的记录。
class FakeCall {
  FakeCall(this.method, this.path, this.query, this.data, this.errorHandler);

  final String method;
  final String path;
  final Map<String, dynamic>? query;
  final Map<String, dynamic>? data;
  final ApiErrorHandler? errorHandler;
}

/// 按路径返回预设响应的假请求对象，记录每次请求，不访问网络。
class FakeConsoleRequest implements MSXRequest {
  final List<FakeCall> calls = [];

  /// 路径 → 响应；值为函数时按本次请求参数生成响应
  final Map<String, dynamic> responses = {};

  /// 路径 → 抛出的错误
  final Map<String, Object> failures = {};

  FakeCall lastCall(String path) =>
      calls.lastWhere((call) => call.path == path);

  List<FakeCall> callsTo(String path) =>
      calls.where((call) => call.path == path).toList();

  Future<dynamic> _respond(
    String method,
    String path,
    Map<String, dynamic>? query,
    Map<String, dynamic>? data,
    ApiErrorHandler? handler,
  ) async {
    calls.add(FakeCall(method, path, query, data, handler));
    final failure = failures[path];
    if (failure != null) {
      throw failure;
    }
    final response = responses[path];
    return response is Function ? response(query ?? data) : response;
  }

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
  }) =>
      _respond('GET', path, queryParameters, data, apiErrorHandler);

  @override
  Future post({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    FormData? formData,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) =>
      _respond('POST', path, queryParameters, data, apiErrorHandler);

  @override
  Future put({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? headers,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) =>
      _respond('PUT', path, queryParameters, data, apiErrorHandler);

  @override
  Future delete({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    topDomain = 'app',
    ApiErrorHandler? apiErrorHandler,
    bool isBehaviorTracker = false,
  }) =>
      _respond('DELETE', path, queryParameters, data, apiErrorHandler);

  /// 下载文件：响应预设为字节列表，记录为 GET_BYTES
  @override
  Future<Uint8List> getBytes({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? queryParameters,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final response = await _respond(
        'GET_BYTES', path, queryParameters, null, apiErrorHandler);
    return Uint8List.fromList(List<int>.from(response as List));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 使用假请求对象的合伙人后台 Repository。
MSXPartnerConsoleRepository fakeConsoleRepository(FakeConsoleRequest request) =>
    MSXPartnerConsoleRepository(request);
