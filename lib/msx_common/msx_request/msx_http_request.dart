import 'package:msx/msx_performance/msx_network_clients.dart';
import 'package:msx/msx_performance/msx_sentry_network_metrics.dart';
import 'package:msx/msx_performance/msx_sentry_error_monitor.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_common/msx_request/msx_platform_headers.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:msx/msx_common/msx_request/msx_biz_error_debug.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_common/msx_request/msx_auth_diagnostics.dart';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'package:msx/msx_common/msx_request/msx_gzip_json.dart';
// import 'package:dio_opentelemetry/dio_opentelemetry.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry/sentry.dart';
import 'package:msx/msx_common/msx_app_network_util.dart';
import 'package:msx/msx_common/msx_device_info_util.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:uuid/uuid.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_session_expiry_handler.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

/// 接口是否拦截这次报错
/// 用作接口报错的时候针对某个特殊业务进行处理
/// true 表示拦截这次并且处理报错 不在通用处理错误
typedef ApiErrorHandler = bool Function(MSXJCBizError error);

/// 判断会话探测响应是否明确表示服务端认定 Token 已失效。
/// 与 [MSXDioWrapper.responseWrapper] 口径一致：HTTP 401/302，或 HTTP 200 且响应体 code == 401。
bool isUnauthorizedSessionProbeResponse({
  required int? statusCode,
  required dynamic data,
}) {
  if (statusCode == 401 || statusCode == 302) {
    return true;
  }
  if (statusCode != 200 || data == null) {
    return false;
  }
  dynamic body = data;
  if (body is String) {
    try {
      body = json.decode(body);
    } catch (_) {
      return false;
    }
  }
  if (body is Map) {
    final code = body['code'];
    if (code == 401 || code == '401') {
      return true;
    }
  }
  return false;
}

/// 业务 HTTP 请求。路径含动态段时，传入带有 `:参数名` 的 `routeTemplate`。
/// 模板仅用于 Sentry 指标，实际请求仍使用原路径。
class MSXRequest {
  late Dio _dio;
  Dio? _sessionProbeDio;
  static const _probeTokenExtraKey = '__msx_probe_token__';
  var headers = <String, String>{};

  MSXUserInfoModel? userInfo;
  MSXAppInfo? appInfo;

  String? host;

  /// 注入无网络 Dio，验证日志持久化等待不会改变交易响应或触发重复请求。
  @visibleForTesting
  MSXRequest.forTesting(Dio dio, {required this.host}) : _dio = dio;

  /// 暴露主 Dio，仅用于测试替换传输层，让真实拦截器链的请求头发到本机服务。
  @visibleForTesting
  Dio get dioForTesting => _dio;

  static final MSXRequest _instance = MSXRequest._internal();
  static final MSXRequest _instance2 = MSXRequest._internal();

  factory MSXRequest() {
    return _instance;
  }

  factory MSXRequest.host(String host) {
    _instance2.host = host;
    return _instance2;
  }

  String _getSchemata() {
    // if (apiEvn == "dev" || apiEvn == "test") {
    //   return "https";
    // }
    return "https";
  }

  String get baseHost => host ?? MSXLineSwitchManager().currentLine.appHost;

  /// 构建完整请求 URL：统一使用 App 当前线路域名（baseHost），并兼容 XCard/内部转账的 /api/v1/ 路径前缀
  String _buildUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return "${_getSchemata()}://$baseHost${_canonicalApiPath(path)}";
  }

  static String _canonicalApiPath(String path) {
    if (path.startsWith("/api/xcard/")) {
      path = path.replaceFirst("/api/xcard/", "/api/v1/xcard/");
    } else if (path.startsWith("/api/int_trf/")) {
      path = path.replaceFirst("/api/int_trf/", "/api/v1/int_trf/");
    }
    return path;
  }

  /// 将业务解包结果交给同一次 HTTP 采样，避免重复上报或重复请求。
  Future<R> _withBusinessTrace<T, R>(
    String path,
    String? routeTemplate,
    String method,
    Future<Response<T>> Function(Map<String, dynamic> extra) send,
    FutureOr<R> Function(Response<T> response) decode, {
    void Function(DioException)? decodeHttpError,
  }) async {
    final trace = MSXBusinessNetworkTrace();
    final stopwatch = Sentry.isEnabled ? (Stopwatch()..start()) : null;
    final environment = jcEnv;
    Response<T>? response;
    Response<dynamic>? failedResponse;
    int? status;
    String? errorCode;
    String? responseCode;
    var outcome = 'client_error';
    try {
      response = await send(trace.requestExtra);
      status = response.statusCode;
      final result = await decode(response);
      outcome = status == null
          ? 'network_error'
          : status >= 200 && status < 300
              ? 'success'
              : 'http_error';
      return result;
    } on MSXJCBizError catch (error) {
      outcome = status == 200 ? 'biz_error' : 'http_error';
      if ((trace.isTracked || stopwatch != null) && status == 200) {
        final envelope =
            _businessErrorEnvelope(error.responseBody ?? response?.data);
        errorCode = _businessErrorCode(envelope);
        responseCode = _safeBusinessErrorCode(envelope?['code']);
        if (errorCode == null && error.type == MSXJCErrorType.unauthorized) {
          errorCode = _safeBusinessErrorCode(error.code);
        }
      }
      rethrow;
    } on DioException catch (error) {
      status = error.response?.statusCode ?? status;
      outcome = MSXSentryNetworkMetrics.dioOutcome(error);
      if (stopwatch != null && status == 500 && outcome == 'http_error') {
        failedResponse = error.response;
      }
      decodeHttpError?.call(error);
      if (trace.isTracked && error.type == DioExceptionType.badResponse) {
        errorCode = _businessErrorCode(
            _businessErrorEnvelope(error.response?.data), httpStatus: status);
      }
      rethrow;
    } catch (_) {
      if (response != null) outcome = 'decode_error';
      rethrow;
    } finally {
      trace.finish(errorCode: errorCode);
      if (stopwatch != null) {
        final route = MSXSentryNetworkMetrics.routeFor(_canonicalApiPath(path),
            routeTemplate:
                routeTemplate == null ? null : _canonicalApiPath(routeTemplate));
        final isBusiness500 = outcome == 'biz_error' && responseCode == '500';
        final isHttp500 = outcome == 'http_error' && status == 500;
        final result =
            isBusiness500 || isHttp500 ? failedResponse ?? response : null;
        Uri? endpoint;
        if (result != null) {
          final responseUri = result.realUri;
          endpoint = MSXSentryNetworkMetrics.httpsEndpoint(responseUri,
              route: responseUri.path == result.requestOptions.uri.path
                  ? route
                  : 'other');
        }
        MSXSentryNetworkMetrics.record(
          environment: environment,
          method: method,
          route: route,
          outcome: outcome,
          elapsed: stopwatch.elapsed,
          status: status,
          businessCode: outcome == 'biz_error' ? errorCode : null,
          responseCode: responseCode,
          endpoint: endpoint,
        );
        if (isBusiness500 && environment == MSXEnv.test) {
          unawaited(MSXSentryErrorMonitor.instance
              .captureQaBusiness500(method: method, endpoint: endpoint));
        }
      }
    }
  }

  static final _businessErrorCodePattern = RegExp(
      r'^(?:-?[0-9]{1,9}|[A-Za-z]{2,24}(?:_(?:[A-Za-z][A-Za-z0-9]{0,15}|[0-9]{1,6}))+)$');

  static String? _safeBusinessErrorCode(Object? value) {
    if (value is! String && value is! int) return null;
    final code = value.toString();
    if (code.length > 64 || code == '0' || code == '200') return null;
    return _businessErrorCodePattern.stringMatch(code) == code ? code : null;
  }

  static Map<dynamic, dynamic>? _businessErrorEnvelope(Object? body) {
    Object? envelope = body;
    if (body is String && body.length <= 4096) {
      try {
        envelope = jsonDecode(body);
      } on FormatException {
        return null;
      }
    }
    return envelope is Map ? envelope : null;
  }

  /// 仅统计已知协议字段中的短错误标识，排除文案、参数和重复的 HTTP 状态码。
  static String? _businessErrorCode(Map<dynamic, dynamic>? envelope,
      {int? httpStatus}) {
    if (envelope == null) return null;
    final detail = envelope['error'];
    final messageInfo = envelope['msgInfo'];
    for (final candidate in [
      envelope['mc'],
      if (envelope['biz'] == 'future' && messageInfo is Map) messageInfo['code'],
      envelope['rc'],
      envelope['code'],
      if (detail is Map) detail['code'],
      envelope['returnCode'],
    ]) {
      final code = _safeBusinessErrorCode(candidate);
      if (code != null && code != httpStatus?.toString()) return code;
    }
    return null;
  }

  /// post 发送 api 接口请求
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
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = _buildUrl(path);
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'POST',
        (extra) => _dio.post(url,
            data: formData ?? data,
            options: Options(extra: extra, headers: headers),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => Pair(response, MSXDioWrapper.responseWrapper(response)),
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      // 成功响应脱敏日志：原始响应体必须经过 msxAuthLogValue 处理，避免 token、邮箱等敏感信息直接输出
      // if (kDebugMode) {
      //   logger.i(
      //       "==========> ✅ post success url = ${Uri.tryParse(url)?.path}, httpStatus = ${response.statusCode}, response = ${msxAuthLogValue(response.data, response: true)}");
      // }
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Post,
            statusCode: response.statusCode,
            header: headers,
            requestData: queryParameters ?? data);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ post error.code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error.type = ${error.runtimeType}, url = ${Uri.tryParse(url)?.path}");
      } else {
        logger.e(
            "==========> ⛔ post error = ${error.runtimeType}, url = ${Uri.tryParse(url)?.path}");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ post queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      if (data != null) {
        logger.e("==========> ⛔ post data = ${msxAuthLogValue(data)}");
      }
      _resolveResponseError(
          url: url,
          e: error,
          apiErrorHandler: apiErrorHandler,
          headers: headers,
          method: Request_Api_Post,
          requestData: queryParameters ?? data,
          isBehaviorTracker: isBehaviorTracker);
      rethrow;
    }
  }

  Future postDynamic({
    required String path,
    String? routeTemplate,
    dynamic data,
    FormData? formData,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = _buildUrl(path);
    logger.e(
        "==========> post url = ${Uri.tryParse(url)?.path}, queryParameters = ${msxAuthLogValue(queryParameters)}");
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'POST',
        (extra) => _dio.post(url,
            data: formData ?? data,
            options: Options(
              extra: extra, headers: headers, contentType: "application/json"),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => Pair(response, MSXDioWrapper.responseWrapper(response)),
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Post,
            statusCode: response.statusCode,
            header: headers,
            requestData: queryParameters ?? data);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ post error.code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error.type = ${error.runtimeType}, url = ${Uri.tryParse(url)?.path}");
      } else {
        logger.e(
            "==========> ⛔ post error = ${error.runtimeType}, url = ${Uri.tryParse(url)?.path}");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ post queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      if (data != null) {
        logger.e("==========> ⛔ post data = ${msxAuthLogValue(data)}");
      }
      _resolveResponseError(
        url: url,
        e: error,
        apiErrorHandler: apiErrorHandler,
        method: Request_Api_Post,
        isBehaviorTracker: isBehaviorTracker,
        headers: headers,
        requestData: queryParameters ?? data,
      );
      rethrow;
    }
  }

  Future postJson({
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
    dynamic Function(Response<dynamic>)? responseDecoder,
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = _buildUrl(path);
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'POST',
        (extra) => _dio.post(url,
            data: formData ?? data,
            options: Options(
              extra: extra, headers: headers, contentType: "application/json"),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => Pair(
          response,
          (responseDecoder ?? MSXDioWrapper.responseWrapper)(response),
        ),
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Post,
            statusCode: response.statusCode,
            header: headers,
            requestData: queryParameters ?? data);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ post error.code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error.type = ${error.runtimeType}, url = ${Uri.tryParse(url)?.path}");
      } else {
        logger.e(
            "==========> ⛔ post error = ${error.runtimeType}, url = ${Uri.tryParse(url)?.path}");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ post queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      if (data != null) {
        logger.e("==========> ⛔ post data = ${msxAuthLogValue(data)}");
      }
      _resolveResponseError(
        url: url,
        e: error,
        apiErrorHandler: apiErrorHandler,
        isBehaviorTracker: isBehaviorTracker,
        method: Request_Api_Post,
        headers: headers,
        requestData: queryParameters ?? data,
      );
      rethrow;
    }
  }

  /// get 发送 api 接口请求
  /// isBehaviorTracker 是否记录用户行为埋点
  Future<Pair<Uri, dynamic>> getOnChainSearch({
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
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = _buildUrl(path);
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'GET',
        (extra) => _dio.get(url,
            data: data,
            options: Options(extra: extra, headers: headers),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => Pair(response, MSXDioWrapper.responseWrapper(response)),
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Get,
            statusCode: response.statusCode,
            requestData: queryParameters ?? data,
            header: this.headers);
      }
      return Pair(response.realUri, dataJSON);
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error_code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error_type = ${error.runtimeType}");
      } else {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error = ${error.runtimeType}");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ get queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      if (data != null) {
        logger.e("==========> ⛔ get data = ${msxAuthLogValue(data)}");
      }
      _resolveResponseError(
          url: url,
          e: error,
          apiErrorHandler: apiErrorHandler,
          isBehaviorTracker: isBehaviorTracker,
          method: Request_Api_Get,
          requestData: queryParameters ?? data,
          headers: headers);
      rethrow;
    }
  }

  /// get 发送 api 接口请求
  /// isBehaviorTracker 是否记录用户行为埋点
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
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = _buildUrl(path);
    int? diagnosticHttpStatus;
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'GET',
        (extra) => _dio.get(url,
            data: data,
            options: Options(
              extra: extra,
              headers: headers,
              responseType: responseType,
            ),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) {
          diagnosticHttpStatus = response.statusCode;
          return Pair(
            response,
            (responseDecoder ?? MSXDioWrapper.responseWrapper)(response),
          );
        },
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      // 成功响应脱敏日志：原始响应体必须经过 msxAuthLogValue 处理，避免 token、邮箱等敏感信息直接输出
      // if (kDebugMode || kEnableDevTool) {
      //   logger.i(
      //       "==========> ✅ get success url = ${Uri.tryParse(url)?.path}, httpStatus = ${response.statusCode}, response = ${msxAuthLogValue(response.data, response: true)}");
      // }
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Get,
            statusCode: response.statusCode,
            diagnosticResponse: response.data,
            requestData: queryParameters ?? data,
            header: this.headers);
      }
      return dataJSON;
    } catch (error) {
      // 保留 GET 失败原因供排错，响应体沿用既有脱敏规则；自定义解码器
      // 同样走此诊断分支，随后继续原有错误处理并抛出原异常。
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error_code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error_type = ${error.runtimeType}, reason = ${error.message}, responseBody = ${msxAuthLogValue(error.responseBody, response: true)}");
      } else if (error is DioException) {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,statusCode = ${error.response?.statusCode}, error = ${error.message}, responseBody = ${msxAuthLogValue(error.response?.data, response: true)}");
      } else {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error = $error");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ get queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      if (data != null) {
        logger.e("==========> ⛔ get data = ${msxAuthLogValue(data)}");
      }
      _resolveResponseError(
          url: url,
          e: error,
          apiErrorHandler: apiErrorHandler,
          isBehaviorTracker: isBehaviorTracker,
          method: Request_Api_Get,
          requestData: queryParameters ?? data,
          headers: headers,
          diagnosticHttpStatus: diagnosticHttpStatus);
      rethrow;
    }
  }

  /// GET 并显式请求 gzip，只给体积很大的公开配置接口使用。
  ///
  /// HTTP/2 适配器不会协商也不会解压 gzip，默认拿到的是未压缩原文
  /// （RWA 现货交易对配置约 1.8MB，gzip 后约 0.3MB）。这里按字节接收，
  /// 由 [msxDecodeJsonBytes] 解压和解析；HTTP/1.1 回退时 dart:io 可能已自动解压，
  /// 按 gzip 魔数判断，不会二次解压。业务码解包和错误处理与 [get] 一致。
  /// 调试工具开启明文响应时，显式协商 identity 并让 Dio 在拦截器之前解析 JSON。
  ///
  /// 每次调用输出一行分段耗时日志（等待、下载、解压解析），成功和失败都会输出，
  /// 用于定位慢在网络还是本地解析。[onTiming] 仅供测试或调用方额外采集。
  Future getGzipJson({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? queryParameters,
    ApiErrorHandler? apiErrorHandler,
    void Function(MSXGzipJsonTiming timing)? onTiming,
  }) async {
    final url = _buildUrl(path);
    final inspectUncompressed = MSXDevToolConfig.inspectUncompressedJson;
    final timing = MSXGzipJsonTiming();
    Object? failure;
    try {
      return await _withBusinessTrace(
        path,
        routeTemplate,
        'GET',
        (extra) => _dio.get<dynamic>(url,
            queryParameters: queryParameters,
            // 第一次下载进度回调即第一块响应体到达，用来拆分“等待”和“下载”。
            onReceiveProgress: (received, _) {
              timing.markFirstByte();
              timing.receivedBytes = received;
            },
            options: Options(
              extra: extra,
              headers: {
                'accept-encoding': inspectUncompressed ? 'identity' : 'gzip',
              },
              responseType:
                  inspectUncompressed ? ResponseType.json : ResponseType.bytes,
            )),
        (response) async {
          timing
            ..statusCode = response.statusCode
            ..contentEncoding = response.headers.value('content-encoding')
            ..markDownloaded();
          dynamic body = response.data;
          if (!inspectUncompressed) {
            // 小压缩体直接解析，超过阈值才转后台，避免 isolate 往返开销。
            final bytes = response.data as List<int>? ?? const <int>[];
            timing.receivedBytes = bytes.length;
            body = bytes.length >= msxGzipJsonIsolateThreshold
                ? await compute(msxDecodeJsonBytes, bytes)
                : msxDecodeJsonBytes(bytes);
          }
          timing.markDecoded();
          return MSXDioWrapper.responseWrapper(Response(
            requestOptions: response.requestOptions,
            data: body,
            statusCode: response.statusCode,
            statusMessage: response.statusMessage,
            headers: response.headers,
          ));
        },
        decodeHttpError: inspectUncompressed ? null : _decodeGzipErrorBody,
      );
    } catch (error) {
      failure = error;
      if (error is DioException) {
        timing.statusCode ??= error.response?.statusCode;
      }
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error_code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error_type = ${error.runtimeType}, reason = ${error.message}");
      } else if (error is DioException) {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,statusCode = ${error.response?.statusCode}, error = ${error.message}");
      } else {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error = $error");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ get queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      _resolveResponseError(
          url: url,
          e: error,
          apiErrorHandler: apiErrorHandler,
          isBehaviorTracker: false,
          method: Request_Api_Get,
          requestData: queryParameters,
          headers: null);
      rethrow;
    } finally {
      // 成功和失败都输出分段耗时；失败时只带异常类型，不带响应内容。
      timing.finish();
      logger.i(
          timing.describe(Uri.tryParse(url)?.path ?? path, failure: failure));
      // 回调只是额外采集，它自己抛错不能改变请求结果：在 finally 里抛出会盖掉
      // 成功的返回值或原始异常。只记录异常类型，不带异常消息。
      try {
        onTiming?.call(timing);
      } catch (callbackError) {
        logger.e('分段耗时回调失败，异常类型: ${callbackError.runtimeType}');
      }
    }
  }

  /// 4xx/5xx 同样按字节接收，解压解析后再交给调用方，和 [get] 一样能读到错误体。
  /// 错误体解不开时保留原始字节，不覆盖原来的 HTTP 错误。
  void _decodeGzipErrorBody(DioException error) {
    final response = error.response;
    final data = response?.data;
    if (response == null || data is! List<int> || data.isEmpty) {
      return;
    }
    try {
      response.data = msxDecodeJsonBytes(data);
    } catch (decodeError) {
      logger.e(
          "==========> ⛔ gzip 错误响应解析失败 url = ${error.requestOptions.uri.path}, statusCode = ${response.statusCode}, type = ${decodeError.runtimeType}");
    }
  }

  /// GET 下载文件内容（例如导出的 Excel），按字节返回，请求头和登录态与 [get] 一致。
  ///
  /// 服务端失败时仍可能以 HTTP 200 返回 JSON：响应为 JSON（content-type 或以 `{` 开头）时
  /// 按 [get] 的业务码规则解包，业务错误抛 [MSXJCBizError]，没有错误码却不是文件时抛
  /// [FormatException]；空文件同样抛 [FormatException]。日志不输出文件内容。
  Future<Uint8List> getBytes({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? queryParameters,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final url = _buildUrl(path);
    try {
      return await _withBusinessTrace(
        path,
        routeTemplate,
        'GET',
        (extra) => _dio.get<List<int>>(url,
            queryParameters: queryParameters,
            options: Options(
              extra: extra,
              responseType: ResponseType.bytes,
              // 与 Web 导出一致；默认的 application/json 会让服务端把二进制当文本输出而损坏文件
              headers: {'Accept': 'application/vnd.ms-excel'},
            )),
        (response) {
          final bytes = response.data ?? const <int>[];
          final contentType =
              response.headers.value(Headers.contentTypeHeader) ?? '';
          // xlsx 是 zip（PK\x03\x04 开头），即使响应头标成 json 也不能按 JSON 解码
          final isZipFile = bytes.length >= 4 &&
              bytes[0] == 0x50 &&
              bytes[1] == 0x4b &&
              bytes[2] == 0x03 &&
              bytes[3] == 0x04;
          final looksJson = !isZipFile &&
              (contentType.contains('json') ||
                  (bytes.isNotEmpty && bytes.first == 0x7b));
          if (looksJson) {
            MSXDioWrapper.responseWrapper(Response(
              requestOptions: response.requestOptions,
              data: msxDecodeJsonBytes(bytes),
              statusCode: response.statusCode,
              statusMessage: response.statusMessage,
              headers: response.headers,
            ));
            throw const FormatException('文件接口返回了 JSON 而非文件内容');
          }
          if (bytes.isEmpty) {
            throw const FormatException('文件内容为空');
          }
          return Uint8List.fromList(bytes);
        },
        decodeHttpError: _decodeGzipErrorBody,
      );
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ getBytes url = ${Uri.tryParse(url)?.path} ,error_code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error_type = ${error.runtimeType}, reason = ${error.message}");
      } else if (error is DioException) {
        logger.e(
            "==========> ⛔ getBytes url = ${Uri.tryParse(url)?.path} ,statusCode = ${error.response?.statusCode}, error = ${error.message}");
      } else {
        logger.e(
            "==========> ⛔ getBytes url = ${Uri.tryParse(url)?.path} ,error_type = ${error.runtimeType}");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ getBytes queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      _resolveResponseError(
          url: url,
          e: error,
          apiErrorHandler: apiErrorHandler,
          isBehaviorTracker: false,
          method: Request_Api_Get,
          requestData: queryParameters,
          headers: null);
      rethrow;
    }
  }

  /// put 发送 api 接口请求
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
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = _buildUrl(path);
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'PUT',
        (extra) => _dio.put(url,
            data: data,
            options: Options(extra: extra, headers: headers),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => Pair(response, MSXDioWrapper.responseWrapper(response)),
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: "put",
            statusCode: response.statusCode,
            requestData: queryParameters ?? data,
            header: headers);
      }
      return dataJSON;
    } catch (e) {
      _resolveResponseError(
          url: url,
          e: e,
          apiErrorHandler: apiErrorHandler,
          isBehaviorTracker: isBehaviorTracker,
          method: 'put',
          requestData: queryParameters ?? data,
          headers: headers);
      rethrow;
    }
  }

  /// delete 发送 api 接口请求
  Future delete({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    topDomain = "app",
    ApiErrorHandler? apiErrorHandler,
    bool isBehaviorTracker = false,
  }) async {
    final url = _buildUrl(path);
    try {
      final tracedResponse = await _withBusinessTrace(
        path,
        routeTemplate,
        'DELETE',
        (extra) => _dio.delete(url,
            data: data,
            options: Options(extra: extra),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => Pair(response, MSXDioWrapper.responseWrapper(response)),
      );
      final response = tracedResponse.first;
      final dataJSON = tracedResponse.second;
      if (isBehaviorTracker) {
        // 开启行为追踪的请求在返回前等待 SQLite 接收；日志失败只作独立诊断，
        // 不将已成功的交易响应改成失败，避免调用方误重试业务请求。
        await MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Delete,
            statusCode: response.statusCode,
            requestData: queryParameters ?? data,
            header: headers);
      }
      return dataJSON;
    } catch (e) {
      _resolveResponseError(
          url: url,
          e: e,
          apiErrorHandler: apiErrorHandler,
          isBehaviorTracker: isBehaviorTracker,
          requestData: queryParameters ?? data,
          headers: headers,
          method: Request_Api_Delete);
      rethrow;
    }
  }

  /// 上传文件 api 接口请求
  Future upload({
    required String path,
    String? routeTemplate,
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final url = _buildUrl(path);
    try {
      return await _withBusinessTrace(
        path,
        routeTemplate,
        'POST',
        (extra) => _dio.post(
          url,
          data: formData,
          options: Options(extra: extra, headers: headers),
          queryParameters: queryParameters,
          cancelToken: cancelToken,
          onSendProgress: onSendProgress,
        ),
        MSXDioWrapper.responseWrapper,
      );
    } catch (e) {
      _resolveResponseError(url: url, e: e, apiErrorHandler: apiErrorHandler);
      rethrow;
    }
  }

  /// 获取服务状态
  Future serverStatus({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final url = _buildUrl(path);
    try {
      return await _withBusinessTrace(
        path,
        routeTemplate,
        'GET',
        (_) => _dio.get(url,
            data: data,
            options: Options(headers: headers),
            queryParameters: queryParameters,
            cancelToken: cancelToken),
        (response) => response.data,
      );
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error_code = ${msxAuthLogValue(error.code, response: true, key: "code")}, error_type = ${error.runtimeType}");
      } else {
        logger.e(
            "==========> ⛔ get url = ${Uri.tryParse(url)?.path} ,error = ${error.runtimeType}");
      }
      if (queryParameters != null) {
        logger.e(
            "==========> ⛔ get queryParameters = ${msxAuthLogValue(queryParameters)}");
      }
      if (data != null) {
        logger.e("==========> ⛔ get data = ${msxAuthLogValue(data)}");
      }
      _resolveResponseError(
          url: url, e: error, apiErrorHandler: apiErrorHandler);
      rethrow;
    }
  }

  _resolveResponseError(
      {required String url,
      required Object e,
      ApiErrorHandler? apiErrorHandler,
      String? method,
      Map<String, dynamic>? requestData,
      Map<String, dynamic>? headers,
      bool isBehaviorTracker = false,
      int? diagnosticHttpStatus}) {
    // 接口请求失败关闭loading
    MSXLoading.dismiss();
    if (e is DioException) {
      if (e.response?.statusCode == 401) {
        MSXErrorFeedback.markHandled(e);
        MSXDioWrapper.handlerJcBizError(MSXJCBizError.unauthorized(
            requestOptions: e.requestOptions,
            code: "401",
            reason: "unauthorized"));
      } else {
        MSXDioWrapper.handlerDioError(e);
      }
      // 如果 e 是 DioException，尝试将它转换为 map 类型
      if (isBehaviorTracker) {
        try {
          Map<String, dynamic>? errorMap;
          errorMap = {
            'type': '网络异常错误',
            'dio_type': e.type.name,
            'message': e.message,
            'error': e.error?.toString(),
          };
          MSXUserBehaviorTracker().trackApiRequestError(url,
              method: method ?? '',
              requestData: requestData,
              error: errorMap,
              statusCode: e.response?.statusCode,
              diagnosticResponse: e.response?.data);
        } catch (e) {}
      }
      return;
    }

    if (e is MSXJCBizError) {
      // 在业务自定义处理之前捕获交易对错误，便于检查 e.requestOptions 和 e.responseBody。
      // 仅 Debug 暂停，不影响 Profile/TestFlight/Release，也不改变后续错误处理。
      if (msxShouldBreakOnInvalidSymbol(
        isDebug: kDebugMode,
        code: e.code,
        message: e.message,
        mc: e.mc,
      )) {
        developer.debugger(message: 'invalid_symbol 业务错误');
      }
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequestError(url,
            method: method ?? '',
            requestData: requestData,
            error: e.toMap(),
            statusCode: diagnosticHttpStatus,
            diagnosticResponse: e.responseBody);
      }

      if (apiErrorHandler == null) {
        MSXDioWrapper.handlerJcBizError(e);
        return;
      }

      if (!apiErrorHandler(e)) {
        MSXDioWrapper.handlerJcBizError(e);
        return;
      }
      MSXErrorFeedback.markHandled(e);
      return;
    }

    if (isBehaviorTracker) {
      MSXUserBehaviorTracker().trackApiRequestError(url,
          method: method ?? '', requestData: requestData, error: '其他错误');
    }
    // todo 需要处理其他错误
    final feedbackError = MSXJCBizError.other(
        requestOptions: RequestOptions(baseUrl: url),
        code: "-1",
        reason: e.toString());
    MSXDioWrapper.handlerJcBizError(feedbackError);
    if (MSXErrorFeedback.wasHandled(feedbackError))
      MSXErrorFeedback.markHandled(e);
  }

  // 事务开始后关闭已存在的业务客户端，并拒绝迟到响应；直到下一进程启动才恢复。
  void _installEnvironmentGate(Dio dio) {
    MSXEnvironmentSwitchGate.register(() => dio.close(force: true));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (MSXEnvironmentSwitchGate.blocked) {
          handler.reject(DioException(
              requestOptions: options,
              type: DioExceptionType.cancel,
              error: 'environment_switch'));
        } else {
          handler.next(options);
        }
      },
      onResponse: (response, handler) {
        if (MSXEnvironmentSwitchGate.blocked) {
          handler.reject(DioException(
              requestOptions: response.requestOptions,
              type: DioExceptionType.cancel,
              error: 'environment_switch'));
        } else {
          handler.next(response);
        }
      },
    ));
  }

  MSXRequest._internal() {
    var options = BaseOptions(
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25));
    _dio = msxCreateMonitoredDio(options);
    _installEnvironmentGate(_dio);
    _dio.httpClientAdapter = _createNetworkAdapter();
    // _dio.interceptors.add(OpenTelemetryDioInterceptor());
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (userInfo != null &&
          userInfo?.token != null &&
          userInfo?.token?.isNotEmpty == true) {
        options.headers["Authorization"] = "Bearer ${userInfo!.token!}";
        if (userInfo!.userId != null) {
          options.headers["userId"] = userInfo!.userId!;
        }
      } else {
        options.headers["Authorization"] = "";
        options.headers["userId"] = "";
      }

      // options.headers["Content-Type"] = "application/json";
      options.headers["lang"] =
          MSXLanguageUtils.getHttpApiLanguageCode(appInfo?.lang ?? "en");
      options.headers.putIfAbsent(
        "my-stonks-lang",
        () => MSXLanguageUtils.getMyStonksLanguageCode(appInfo?.lang ?? "en"),
      );
      // 默认 JSON；文件下载等调用方显式指定的 Accept 不覆盖
      msxApplyDefaultAcceptHeader(options.headers);
      options.headers["device"] = "app";
      options.headers["client-code"] = appInfo?.deviceId ?? "";
      options.headers["jc-host"] = baseHost;
      options.headers["app-channel"] = appInfo?.appChannel ?? "";
      options.headers["mobile"] = appInfo?.os ?? "Flutter";
      msxApplyPlatformHeaders(options.headers,
          isIOS: Platform.isIOS, isAndroid: Platform.isAndroid);
      options.headers["app-version-code"] = appInfo?.versionCode ?? "";
      options.headers["app-version-name"] = appInfo?.versionName ?? "";
      if (appInfo?.userAgent?.isNotEmpty == true) {
        options.headers["MCMUser-Agent"] = appInfo?.userAgent ?? "";
      }
      options.headers["device-name"] = appInfo?.deviceName ?? "flutter";
      options.headers["reqid"] = const Uuid().v4().replaceAll('-', '');
      options.headers["api-version"] = "1";
      // 设备制造商
      final manufacturer = MSXDeviceInfoUtil().getDeviceManufacturer();
      options.headers["device-manufacturer"] = manufacturer;
      // 网络环境
      String netType = MSXAppNetworkUtil().getNetType();
      options.headers["network-environment"] = netType;

      if (MSXDevToolConfig.devOpen) {
        if (MSXDevToolConfig.pipId.isNotEmpty) {
          options.headers["x-ju-lane-tag"] = MSXDevToolConfig.pipId;
        }
      }

      return handler.next(options);
    }));
    if (kDebugMode || kProfileMode || kEnableDevTool) {
      // ManaDioCollector uses `implements Interceptor` instead of `extends
      // Interceptor`, so it never inherits Interceptor's private chain
      // continuation methods (e.g. _invokeError). Dio calls those directly
      // on registered interceptors, which throws NoSuchMethodError on every
      // request that hits onError. Wrapping in InterceptorsWrapper (which
      // does extend Interceptor correctly) and forwarding to it sidesteps
      // the bug without touching the third-party package.
      final manaDioCollector = ManaDioCollector();
      // listen-key 响应本身就是私有订阅凭据，不交给调试采集器保存请求或响应。
      bool isPrivateStreamKey(RequestOptions options) =>
          options.uri.path.endsWith('/user/listen-key');
      _dio.interceptors.add(InterceptorsWrapper(
        onRequest: (o, h) => isPrivateStreamKey(o)
            ? h.next(o)
            : manaDioCollector.onRequest(o, h),
        onResponse: (r, h) => isPrivateStreamKey(r.requestOptions)
            ? h.next(r)
            : manaDioCollector.onResponse(r, h),
        onError: (e, h) => isPrivateStreamKey(e.requestOptions)
            ? h.next(e)
            : manaDioCollector.onError(e, h),
      ));
    }
  }

  Dio createStandaloneDio({bool enableDebugTools = true}) {
    final options = BaseOptions(
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25));
    final dio = msxCreateMonitoredDio(options);
    _installEnvironmentGate(dio);
    // final httpClient = rhttp.RhttpCompatibleClient.createSync();
    // dio.httpClientAdapter = ConversionLayerAdapter(httpClient);
    dio.httpClientAdapter = _createNetworkAdapter();
    // dio.interceptors.add(OpenTelemetryDioInterceptor());
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (userInfo != null &&
          userInfo?.token != null &&
          userInfo?.token?.isNotEmpty == true) {
        options.headers["Authorization"] = "Bearer ${userInfo!.token!}";
        if (userInfo!.userId != null) {
          options.headers["userId"] = userInfo!.userId!;
        }
      } else {
        options.headers["Authorization"] = "";
        options.headers["userId"] = "";
      }

      options.headers["lang"] =
          MSXLanguageUtils.getHttpApiLanguageCode(appInfo?.lang ?? "en");
      options.headers.putIfAbsent(
        "my-stonks-lang",
        () => MSXLanguageUtils.getMyStonksLanguageCode(appInfo?.lang ?? "en"),
      );
      msxApplyDefaultAcceptHeader(options.headers);
      options.headers["device"] = "app";
      options.headers["client-code"] = appInfo?.deviceId ?? "";
      options.headers["jc-host"] = baseHost;
      options.headers["app-channel"] = appInfo?.appChannel ?? "";
      options.headers["mobile"] = appInfo?.os ?? "Flutter";
      msxApplyPlatformHeaders(options.headers,
          isIOS: Platform.isIOS, isAndroid: Platform.isAndroid);
      options.headers["app-version-code"] = appInfo?.versionCode ?? "";
      options.headers["app-version-name"] = appInfo?.versionName ?? "";
      if (appInfo?.userAgent?.isNotEmpty == true) {
        options.headers["MCMUser-Agent"] = appInfo?.userAgent ?? "";
      }
      options.headers["device-name"] = appInfo?.deviceName ?? "flutter";
      options.headers["reqid"] = const Uuid().v4().replaceAll('-', '');
      options.headers["api-version"] = "1";
      final manufacturer = MSXDeviceInfoUtil().getDeviceManufacturer();
      options.headers["device-manufacturer"] = manufacturer;
      String netType = MSXAppNetworkUtil().getNetType();
      options.headers["network-environment"] = netType;
      if (MSXDevToolConfig.devOpen) {
        if (MSXDevToolConfig.pipId.isNotEmpty) {
          options.headers["x-ju-lane-tag"] = MSXDevToolConfig.pipId;
        }
      }
      return handler.next(options);
    }));

    if (enableDebugTools && (kDebugMode || kProfileMode || kEnableDevTool)) {
      // See comment on the other ManaDioCollector() registration above.
      final manaDioCollector = ManaDioCollector();
      dio.interceptors.add(InterceptorsWrapper(
        onRequest: (o, h) => manaDioCollector.onRequest(o, h),
        onResponse: (r, h) => manaDioCollector.onResponse(r, h),
        onError: (e, h) => manaDioCollector.onError(e, h),
      ));
    }

    return dio;
  }

  ///判断网络状态
  checkNetWork() {
    MSXAppNetworkUtil().isConnected().then((value) {
      if (!value) {
        EasyDebounce.debounce(
            "no_network_connect", const Duration(milliseconds: 1000), () {
          XCMToast.error(
              'The current network is unavailable, please check your network settings');
        });
      }
    });
  }

  // 所有主 API 与独立 Dio 共用代理策略；清除手动代理后自动回到系统代理。
  HttpClientAdapter _createNetworkAdapter() => msxCreateNetworkAdapter(
        manualProxy: () =>
            msxParseProxy(MSXDevToolConfig.proxyIp, MSXDevToolConfig.proxyPort),
      );

  Dio _getSessionProbeDio() {
    final existing = _sessionProbeDio;
    if (existing != null) return existing;
    final dio = createStandaloneDio(enableDebugTools: false);
    dio.options.connectTimeout = const Duration(seconds: 5);
    // createStandaloneDio 的前置拦截器会根据当前 userInfo 覆写 Authorization，
    // 这里追加后置拦截器，固定写入发起探测时捕获的 token，防止竞态篡改探测凭据。
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final probeToken = options.extra[_probeTokenExtraKey];
        if (probeToken is String && probeToken.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $probeToken';
        }
        return handler.next(options);
      },
    ));
    _sessionProbeDio = dio;
    return dio;
  }

  /// 静默校验指定 token 是否已收到服务端 401/302 失效响应：
  /// 走独立 Dio 实例与 validateStatus，不触发全局错误提示、loading 或递归 401 处理。
  Future<bool> isSessionTokenExpired(
    String token, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (token.isEmpty) return false;
    try {
      final response = await _getSessionProbeDio().get<dynamic>(
        _buildUrl('/ex/user/user/getUserInfo'),
        options: Options(
          extra: {_probeTokenExtraKey: token},
          validateStatus: (_) => true,
          sendTimeout: timeout,
          receiveTimeout: timeout,
        ),
      );
      return isUnauthorizedSessionProbeResponse(
        statusCode: response.statusCode,
        data: response.data,
      );
    } catch (error) {
      logger.w('登录入口会话校验异常: type=${error.runtimeType}');
      return false;
    }
  }

  void configProxy() {
    _dio.httpClientAdapter.close(force: false);
    _dio.httpClientAdapter = _createNetworkAdapter();
    final probeDio = _sessionProbeDio;
    if (probeDio != null) {
      probeDio.httpClientAdapter.close(force: false);
      probeDio.httpClientAdapter = _createNetworkAdapter();
    }
  }

  void resetProxy() => configProxy();
}

class MSXDioWrapper {
  /*
   * error统一处理
   */
  static void handlerDioError(DioException e, {bool isProEnv = true}) {
    if (e.type == DioExceptionType.connectionTimeout) {
      if (!isProEnv) {
        XCMToast.error("${e.message} ${e.requestOptions.path}");
      }
    } else if (e.type == DioExceptionType.sendTimeout) {
      if (!isProEnv) {
        XCMToast.error("${e.message} ${e.requestOptions.path}");
      }
    } else if (e.type == DioExceptionType.receiveTimeout) {
      if (!isProEnv) {
        XCMToast.error("${e.message} ${e.requestOptions.path}");
      }
    } else if (e.type == DioExceptionType.badCertificate) {
      if (!isProEnv) {
        XCMToast.error("${e.message} ${e.requestOptions.path}");
      }
    } else if (e.type == DioExceptionType.badResponse) {
      logger.e("请求错误 ${e.type}");
    } else if (e.type == DioExceptionType.connectionError) {
      logger.e("请求错误 ${e.type}");
    } else if (e.type == DioExceptionType.cancel) {
      logger.e("取消 ${e.type}");
    } else if (e.type == DioExceptionType.unknown) {
      logger.e("未知错误 ${e.type}, message: ${e.message}, error: ${e.error}");
      if (e.error is SocketException) {
        final socketException = e.error as SocketException;
        logger.e("未知错误 ${socketException.runtimeType}");
        if (socketException.message.startsWith("Failed host")) {}
      }
    }
  }

  ///只打开一次登录页面的标识位
  static bool hasInLoginPage = false;

  /// 401 会话失效处理器：生产依赖在此装配，测试直接构造 [MSXSessionExpiryHandler] 注入替身。
  static final MSXSessionExpiryHandler sessionExpiryHandler =
      MSXSessionExpiryHandler(
    hasActiveSession: () => MSXRequest().userInfo?.token?.isNotEmpty == true,
    isAuthFlowActive: () => MSXLoginRouters.isAuthFlowActive(),
    endRequestSession: () => MSXRequest().userInfo = null,
    clearLocalAuth: () => MSXUserCenterRepository().logoutClearData(),
    clearUserInfo: () => MSXUserInfoManager().clearUserInfo(),
    resetCountryPopTime: () => MSXHomeRepository().setSetCountryPopTime(0),
    publishLoggedOut: () => eventBus
        .fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true)),
    publishSilentLoggedOut: (resetRoute) => eventBus.fire(
        MSXUserLoginStatusEvent(
            isLogin: false, toLoginPage: false, resetRoute: resetRoute)),
    pushToLogin: () => pushToLogin(),
    hasLoginPage: () => hasInLoginPage,
    markLoginPage: () => hasInLoginPage = true,
    onCleanupError: (step, error) =>
        logger.e('会话失效清理失败: step=$step, type=${error.runtimeType}'),
  );

  static void handlerJcBizError(MSXJCBizError e) {
    if (e.type == MSXJCErrorType.unauthorized) {
      MSXErrorFeedback.markHandled(e);
      logger.e("登录失效");
      // 统一走会话失效处理：已登录会话会广播登出事件，使账号相关页面清理数据。
      sessionExpiryHandler.handle();
    } else {
      // RWA 与普通合约共用服务端错误码，只按请求所属市场区分未开通提示。
      if (e.isRwaContractNotOpen) {
        final context = Global.navigatorKey.currentContext;
        if (context != null && context.mounted) {
          XCMToast.error(context.l10n().rwa_contract_not_open);
          MSXErrorFeedback.markHandled(e);
        }
        return;
      }
      switch (e.type) {
        case MSXJCErrorType.jc3:
          final context = Global.navigatorKey.currentContext;
          if (context != null && context.mounted) {
            final maList = e.ma.map((it) => it.toString()).toList();
            String? displayMsg;

            // 1. 优先尝试使用业务错误码（如 UC_SERVICE_USER_IMPL_037）到本地语言包匹配
            if (e.code.isNotEmpty) {
              final localized =
                  MSXLocalizationUtils.getString(context, e.code, args: maList);
              if (localized != e.code) {
                displayMsg = localized;
              }
            }

            // 2. 若 code 未在语言包中匹配，再尝试使用 e.message 作为 key 匹配
            if (displayMsg == null && e.message.isNotEmpty) {
              final localized = MSXLocalizationUtils.getString(
                  context, e.message,
                  args: maList);
              if (localized != e.message) {
                displayMsg = localized;
              }
            }

            // 3. 兜底展示：若均未在语言包中匹配，则展示后端返回的原始文本或错误码
            displayMsg ??= e.message.isNotEmpty ? e.message : e.code;

            // 接口地址保留在请求日志中，用户提示只展示业务错误文案。
            XCMToast.error(displayMsg);
            if (displayMsg.isNotEmpty) MSXErrorFeedback.markHandled(e);
            // adjust loginFailure
          }
          break;
        case MSXJCErrorType.jc4:
          final context = Global.navigatorKey.currentContext;
          if (context != null && context.mounted) {
            final maList = e.ma.map((it) => it.toString()).toList();
            String? displayMsg;

            // 1. 优先使用错误码匹配本地语言包
            if (e.code.isNotEmpty) {
              final localized =
                  MSXLocalizationUtils.getString(context, e.code, args: maList);
              if (localized != e.code) {
                displayMsg = localized;
              }
            }

            // 2. 若 code 未匹配到，再尝试使用 mc 作为 key 匹配
            if (displayMsg == null && e.mc.isNotEmpty) {
              final localized =
                  MSXLocalizationUtils.getString(context, e.mc, args: maList);
              if (localized != e.mc) {
                displayMsg = localized;
              }
            }

            // 3. 兜底展示
            displayMsg ??= e.mc.isNotEmpty ? e.mc : e.code;

            // 接口地址保留在请求日志中，用户提示只展示业务错误文案。
            XCMToast.error(displayMsg);
            if (displayMsg.isNotEmpty) MSXErrorFeedback.markHandled(e);
          }
          break;
        default:
          // 接口地址保留在请求日志中，用户提示只展示业务错误文案。
          XCMToast.error(e.message);
          if (Global.navigatorKey.currentState?.context.mounted == true &&
              e.message.isNotEmpty) {
            MSXErrorFeedback.markHandled(e);
          }
      }
    }
  }

  static dynamic responseWrapper(Response response) {
    if (response.statusCode == 200) {
      /// 登录状态失效或者未登录
      var data = response.data;
      if (data is String) {
        Map<String, dynamic> jsonData = json.decode(data);
        data = jsonData;
      }

      if (data["rc"] == 0) {
        return data["result"]; // jc4 result
      }

      if (data["code"] == 0 || data["code"] == 200) {
        if (data["data"] != null) {
          return data["data"];
        }
        if (data["result"] != null) {
          return data["result"];
        }
        if (data["data"] == null && data["result"] == null) {
          return;
        }
        // jc3 data
      }

      if (data['returnCode'] == 0) {
        return data['result'];
      }

      if (data["returnCode"] == 0) {
        return data["result"]; // jc3 data
      }

      if (data["mc"] != null) {
        // jc4 业务code
        throw MSXJCBizError.jc4(
            requestOptions: response.requestOptions,
            response: response,
            responseBody: response.data,
            code: data['rc']?.toString() ?? "1",
            mc: data["mc"] ?? "",
            ma: data['ma'] ?? [].map((e) => e.toString()));
      }

      if (data['code'] == 401) {
        throw MSXJCBizError.unauthorized(
            requestOptions: response.requestOptions,
            code: "401",
            reason: "unauthorized");
      }

      dynamic msgInfo = data['msgInfo'];

      dynamic args = msgInfo;
      if (msgInfo is Map && msgInfo.containsKey('args')) {
        args = msgInfo['args'];
      }

      if (data["biz"] == "future" && msgInfo != null) {
        throw MSXJCBizError.jc3(
            requestOptions: response.requestOptions,
            responseBody: response.data,
            code: data['code']?.toString() ?? "1",
            ma: (args is List)
                ? args.map((e) => e.toString()).toList()
                : (args is String)
                    ? [args]
                    : [],
            reason: msgInfo['code']);
      }
      if (data["code"] != null) {
        // jc3 业务code
        throw MSXJCBizError.jc3(
            requestOptions: response.requestOptions,
            responseBody: response.data,
            code: data['code']?.toString() ?? "1",
            ma: (args is List)
                ? args.map((e) => e.toString()).toList()
                : (args is String)
                    ? [args]
                    : [],
            reason: data['info'] ?? data['msg'] ?? "");
      }

      if (data["error"] != null) {
        // jc3 合约业务code
        throw MSXJCBizError.jc3(
            requestOptions: response.requestOptions,
            responseBody: response.data,
            code: data['error']['code']?.toString() ?? '1',
            ma: (args is List)
                ? args.map((e) => e.toString()).toList()
                : (args is String)
                    ? [args]
                    : [],
            reason: data['error']['msg'] ?? '');
      }

      // 其他 报错
      throw MSXJCBizError.other(
          requestOptions: response.requestOptions,
          code: response.statusCode.toString(),
          response: response,
          responseBody: response.data,
          reason: response.toString());
    } else if (response.statusCode == 401 || response.statusCode == 302) {
      logger.d({
        'httpStatus': response.statusCode,
        'body': msxAuthLogValue(response.data, response: true)
      });
      throw MSXJCBizError.unauthorized(
          requestOptions: response.requestOptions,
          code: response.statusCode.toString(),
          responseBody: response.data,
          reason: "unauthorized");
    } else {
      logger.d({
        'httpStatus': response.statusCode,
        'body': msxAuthLogValue(response.data, response: true)
      });
      throw MSXJCBizError.other(
          // 其他 报错
          requestOptions: response.requestOptions,
          code: response.statusCode.toString(),
          response: response,
          responseBody: response.data,
          reason: response.toString());
    }
  }
}
