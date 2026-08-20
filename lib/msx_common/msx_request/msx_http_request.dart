import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:dio_opentelemetry/dio_opentelemetry.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_app_network_util.dart';
import 'package:msx/msx_common/msx_device_info_util.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:uuid/uuid.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

/// 接口是否拦截这次报错
/// 用作接口报错的时候针对某个特殊业务进行处理
/// true 表示拦截这次并且处理报错 不在通用处理错误
typedef ApiErrorHandler = bool Function(MSXJCBizError error);

class MSXRequest {
  late Dio _dio;
  var headers = <String, String>{};
  // static const String _riskTrace = '[RISK_TOKEN_TRACE]';

  MSXUserInfoModel? userInfo;
  MSXAppInfo? appInfo;

  String? host;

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

  /// post 发送 api 接口请求
  Future post({
    required String path,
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
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.post(url,
          data: formData ?? data,
          options: Options(headers: headers),
          queryParameters: queryParameters,
          cancelToken: cancelToken);

      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Post,
            statusCode: response.statusCode,
            header: headers,
            responseData: response.data,
            requestData: queryParameters ?? data);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ post error.code = ${error.code}, error.message = ${error.message}, url = $url");
      } else {
        logger.e("==========> ⛔ post error = $error, url = $url");
      }
      if (queryParameters != null) {
        logger.e("==========> ⛔ post queryParameters = $queryParameters");
      }
      if (data != null) {
        logger.e("==========> ⛔ post data = $data");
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
    final url = "${_getSchemata()}://$baseHost$path";
    logger.e("==========> post url = $url, queryParameters = $queryParameters");
    try {
      final response = await _dio.post(url,
          data: formData ?? data,
          options: Options(headers: headers, contentType: "application/json"),
          queryParameters: queryParameters,
          cancelToken: cancelToken);
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Post,
            statusCode: response.statusCode,
            header: headers,
            responseData: response.data,
            requestData: queryParameters ?? data);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ post error.code = ${error.code}, error.message = ${error.message}, url = $url");
      } else {
        logger.e("==========> ⛔ post error = $error, url = $url");
      }
      if (queryParameters != null) {
        logger.e("==========> ⛔ post queryParameters = $queryParameters");
      }
      if (data != null) {
        logger.e("==========> ⛔ post data = $data");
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
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.post(url,
          data: formData ?? data,
          options: Options(headers: headers, contentType: "application/json"),
          queryParameters: queryParameters,
          cancelToken: cancelToken);
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Post,
            statusCode: response.statusCode,
            header: headers,
            responseData: response.data,
            requestData: queryParameters ?? data);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ post error.code = ${error.code}, error.message = ${error.message}, url = $url");
      } else {
        logger.e("==========> ⛔ post error = $error, url = $url");
      }
      if (queryParameters != null) {
        logger.e("==========> ⛔ post queryParameters = $queryParameters");
      }
      if (data != null) {
        logger.e("==========> ⛔ post data = $data");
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
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.get(url,
          data: data,
          options: Options(headers: headers),
          queryParameters: queryParameters,
          cancelToken: cancelToken);
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Get,
            statusCode: response.statusCode,
            responseData: response.data,
            requestData: queryParameters ?? data,
            header: this.headers);
      }
      return Pair(response.realUri, dataJSON);
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = $url ,error_code = ${error.code}, error_message = ${error.message}");
      } else {
        logger.e("==========> ⛔ get url = $url ,error = $error");
      }
      if (queryParameters != null) {
        logger.e("==========> ⛔ get queryParameters = $queryParameters");
      }
      if (data != null) {
        logger.e("==========> ⛔ get data = $data");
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
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.get(url,
          data: data,
          options: Options(headers: headers),
          queryParameters: queryParameters,
          cancelToken: cancelToken);
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Get,
            statusCode: response.statusCode,
            responseData: response.data,
            requestData: queryParameters ?? data,
            header: this.headers);
      }
      return dataJSON;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = $url ,error_code = ${error.code}, error_message = ${error.message}");
      } else {
        logger.e("==========> ⛔ get url = $url ,error = $error");
      }
      if (queryParameters != null) {
        logger.e("==========> ⛔ get queryParameters = $queryParameters");
      }
      if (data != null) {
        logger.e("==========> ⛔ get data = $data");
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

  /// put 发送 api 接口请求
  Future put({
    required String path,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) async {
    if (showNetError) {
      checkNetWork();
    }
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.put(url,
          data: data, queryParameters: queryParameters, cancelToken: cancelToken);
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: "put",
            statusCode: response.statusCode,
            responseData: response.data,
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
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    topDomain = "app",
    ApiErrorHandler? apiErrorHandler,
    bool isBehaviorTracker = false,
  }) async {
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.delete(url,
          data: data, queryParameters: queryParameters, cancelToken: cancelToken);
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequest(url,
            method: Request_Api_Delete,
            statusCode: response.statusCode,
            responseData: response.data,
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
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.post(
        url,
        data: formData,
        options: Options(headers: headers),
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );
      final dataJSON = MSXDioWrapper.responseWrapper(response);
      return dataJSON;
    } catch (e) {
      _resolveResponseError(url: url, e: e, apiErrorHandler: apiErrorHandler);
      rethrow;
    }
  }

  /// 外部get请求
  Future externalGet({
    required String url,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get(url, data: data, queryParameters: queryParameters);
      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw MSXJCBizError.other(
          // 其他 报错
            requestOptions: response.requestOptions,
            code: response.statusCode.toString(),
            reason: response.toString());
      }
    } catch (e) {
      _resolveResponseError(url: url, e: e);
    }
  }

  /// 获取服务状态
  Future serverStatus({
    required String path,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
  }) async {
    final url = "${_getSchemata()}://$baseHost$path";
    try {
      final response = await _dio.get(url,
          data: data,
          options: Options(headers: headers),
          queryParameters: queryParameters,
          cancelToken: cancelToken);
      // logger.e("==========> get url = $url");
      // logger.e("==========> get queryParameters = $queryParameters");
      return response.data;
    } catch (error) {
      if (error is MSXJCBizError) {
        logger.e(
            "==========> ⛔ get url = $url ,error_code = ${error.code}, error_message = ${error.message}");
      } else {
        logger.e("==========> ⛔ get url = $url ,error = $error");
      }
      if (queryParameters != null) {
        logger.e("==========> ⛔ get queryParameters = $queryParameters");
      }
      if (data != null) {
        logger.e("==========> ⛔ get data = $data");
      }
      _resolveResponseError(url: url, e: error, apiErrorHandler: apiErrorHandler);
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
        bool isBehaviorTracker = false}) {
    // 接口请求失败关闭loading
    MSXLoading.dismiss();
    if (e is DioException) {
      if (e.response?.statusCode == 401) {
        MSXDioWrapper.handlerJcBizError(MSXJCBizError.unauthorized(
            requestOptions: e.requestOptions, code: "401", reason: "unauthorized"));
      } else {
        MSXDioWrapper.handlerDioError(e);
      }
      // 如果 e 是 DioException，尝试将它转换为 map 类型
      if (isBehaviorTracker) {
        try {
          Map<String, dynamic>? errorMap;
          errorMap = {
            'type': '网络异常错误',
            'message': e.message,
            'error': e.error?.toString(),
          };
          MSXUserBehaviorTracker().trackApiRequestError(url,
              method: method ?? '', requestData: requestData, error: errorMap);
        } catch (e) {
        }
      }
      return;
    }

    if (e is MSXJCBizError) {
      if (isBehaviorTracker) {
        MSXUserBehaviorTracker().trackApiRequestError(url,
            method: method ?? '', requestData: requestData, error: e.toMap());
      }

      if (apiErrorHandler == null) {
        MSXDioWrapper.handlerJcBizError(e);
        return;
      }

      if (!apiErrorHandler(e)) {
        MSXDioWrapper.handlerJcBizError(e);
        return;
      }
      return;
    }

    if (isBehaviorTracker) {
      MSXUserBehaviorTracker()
          .trackApiRequestError(url, method: method ?? '', requestData: requestData, error: '其他错误');
    }
    // todo 需要处理其他错误
    MSXDioWrapper.handlerJcBizError(MSXJCBizError.other(
        requestOptions: RequestOptions(baseUrl: url), code: "-1", reason: e.toString()));
  }

  MSXRequest._internal() {
    var options = BaseOptions(
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25));
    _dio = Dio(options);
    _dio.httpClientAdapter = Http2Adapter(
      ConnectionManager(idleTimeout: const Duration(seconds: 100)), // 管理连接复用
    );
    _dio.interceptors.add(OpenTelemetryDioInterceptor());
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
      if (userInfo != null && userInfo?.token != null && userInfo?.token?.isNotEmpty == true) {
        options.headers["Authorization"] = "Bearer ${userInfo!.token!}";
        if (userInfo!.userId != null) {
          options.headers["userId"] = userInfo!.userId!;
        }
      } else {
        options.headers["Authorization"] = "";
        options.headers["userId"] = "";
      }
      if (options.method == 'POST') {
        // 判断请求方法
        String riskToken = MSXUserInfoCase().riskToken ?? "";
        options.headers['X-FINGER-TOKEN'] = riskToken.length <= 40 ? riskToken : "AS_FALLBACK";
        // logger.i(
        //   '$_riskTrace dio_onRequest => ${options.method} ${options.uri} '
        //   'X-FINGER-TOKEN=${options.headers['X-FINGER-TOKEN']}',
        // );
      }
      // options.headers["Content-Type"] = "application/json";
      options.headers["lang"] = MSXLanguageUtils.getHttpApiLanguageCode(appInfo?.lang ?? "en");
      options.headers['Accept'] = 'application/json';
      options.headers["device"] = "app";
      options.headers["client-code"] = appInfo?.deviceId ?? "";
      options.headers["Accept"] = "application/json";
      options.headers["jc-host"] = baseHost;
      options.headers["app-channel"] = appInfo?.appChannel ?? "";
      options.headers["mobile"] = appInfo?.os ?? "Flutter";
      options.headers["app-os"] = appInfo?.os ?? "Flutter";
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
      _dio.interceptors.add(InterceptorsWrapper(
        onRequest: (o, h) => manaDioCollector.onRequest(o, h),
        onResponse: (r, h) => manaDioCollector.onResponse(r, h),
        onError: (e, h) => manaDioCollector.onError(e, h),
      ));
      configProxy();
    }
  }

  Dio createStandaloneDio({bool enableDebugTools = true}) {
    final options = BaseOptions(
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25));
    final dio = Dio(options);
    // final httpClient = rhttp.RhttpCompatibleClient.createSync();
    // dio.httpClientAdapter = ConversionLayerAdapter(httpClient);
    dio.httpClientAdapter = Http2Adapter(
      ConnectionManager(idleTimeout: const Duration(seconds: 100)),
    );
    dio.interceptors.add(OpenTelemetryDioInterceptor());
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (userInfo != null && userInfo?.token != null && userInfo?.token?.isNotEmpty == true) {
        options.headers["Authorization"] = "Bearer ${userInfo!.token!}";
        if (userInfo!.userId != null) {
          options.headers["userId"] = userInfo!.userId!;
        }
      } else {
        options.headers["Authorization"] = "";
        options.headers["userId"] = "";
      }
      if (options.method == 'POST') {
        String riskToken = MSXUserInfoCase().riskToken ?? "";
        options.headers['X-FINGER-TOKEN'] = riskToken.length <= 40 ? riskToken : "AS_FALLBACK";
        // print("RiskSdk X-FINGER-TOKEN => $riskToken");
      }
      options.headers["lang"] = MSXLanguageUtils.getHttpApiLanguageCode(appInfo?.lang ?? "en");
      options.headers['Accept'] = 'application/json';
      options.headers["device"] = "app";
      options.headers["client-code"] = appInfo?.deviceId ?? "";
      options.headers["Accept"] = "application/json";
      options.headers["jc-host"] = baseHost;
      options.headers["app-channel"] = appInfo?.appChannel ?? "";
      options.headers["mobile"] = appInfo?.os ?? "Flutter";
      options.headers["app-os"] = appInfo?.os ?? "Flutter";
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
      _configProxyForDio(dio);
    }

    return dio;
  }

  ///判断网络状态
  checkNetWork() {
    MSXAppNetworkUtil().isConnected().then((value) {
      if (!value) {
        EasyDebounce.debounce("no_network_connect", const Duration(milliseconds: 1000), () {
          XCMToast.error('The current network is unavailable, please check your network settings');
        });
      }
    });
  }

  void configProxy() {
    // Dio 6.x 计划让你通过继承 IOHttpClientAdapter 并重写 createHttpClient 实现自定义代理。
    // 但目前（5.x）直接重写 createHttpClient 会报错（如你前面遇到的），所以只能用 onHttpClientCreate。
    if (MSXDevToolConfig.proxyIp.isNotEmpty) {

      ///改造////
      _dio.httpClientAdapter = IOHttpClientAdapter();

      final adapter = _dio.httpClientAdapter as IOHttpClientAdapter;
      adapter.onHttpClientCreate = (HttpClient client) {
        client.findProxy = (uri) {
          return "PROXY ${MSXDevToolConfig.proxyIp}:${MSXDevToolConfig.proxyPort};";
        };
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
        return client;
      };
    }
  }

  void resetProxy() {
    final adapter = IOHttpClientAdapter();
    _dio.httpClientAdapter = adapter;
  }

  void _configProxyForDio(Dio target) {
    if (MSXDevToolConfig.proxyIp.isNotEmpty) {

      /// 改造 ///
      target.httpClientAdapter = IOHttpClientAdapter();

      final adapter = target.httpClientAdapter as IOHttpClientAdapter;
      adapter.onHttpClientCreate = (HttpClient client) {
        client.findProxy = (uri) {
          return "PROXY ${MSXDevToolConfig.proxyIp}:${MSXDevToolConfig.proxyPort};";
        };
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
        return client;
      };
    }
  }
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
      logger.e("请求错误 ${e.message}");
    } else if (e.type == DioExceptionType.connectionError) {
      logger.e("请求错误 ${e.message}");
    } else if (e.type == DioExceptionType.cancel) {
      logger.e("取消 ${e.message}");
    } else if (e.type == DioExceptionType.unknown) {
      logger.e("未知错误 ${e.message}");
      if (e.error is SocketException) {
        final socketException = e.error as SocketException;
        logger.e("未知错误 ${socketException.message}");
        if (socketException.message.startsWith("Failed host")) {}
      }
    }
  }


  ///只打开一次登录页面的标识位
  static bool hasInLoginPage = false;

  static void handlerJcBizError(MSXJCBizError e) {
    if (e.type == MSXJCErrorType.unauthorized) {
      logger.e("登录失效");
      MSXUserCenterRepository().logoutClearData();
      MSXUserInfoManager().clearUserInfo();
      MSXRequest().userInfo = null;
      MSXHomeRepository().setSetCountryPopTime(0);
      if (!hasInLoginPage) {
        hasInLoginPage = true;
        pushToLogin();
      }
    } else {
      switch (e.type) {
        case MSXJCErrorType.jc3:
          if (e.message.isNotEmpty) {
            final maList = e.ma.map((it) => it.toString()).toList();
            final context = Global.navigatorKey.currentContext;
            if(context != null && context.mounted){
              var value =  MSXLocalizationUtils.getString(context,e.message,args: maList);
              String subtitle = "";
              if (kDebugMode) {
                subtitle = e.requestOptions.path;
              }
              XCMToast.error(value, subtitle: subtitle);
              //adjust loginFailure
              MSXAdjustManager().setAdjustEvent(MSXAdjustCode().loginFailure, MSXAdEventType.Other);
            }
          } else if (e.code.isNotEmpty) {
            final context = Global.navigatorKey.currentContext;
            if(context != null && context.mounted){
              var value =  MSXLocalizationUtils.getString(context,e.code);
              String subtitle = "";
              if (kDebugMode) {
                subtitle = e.requestOptions.path;
              }
              XCMToast.error(value, subtitle: subtitle);
            }
          }
          break;
        case MSXJCErrorType.jc4:
          final maList = e.ma.map((it) => it.toString()).toList();
          final context = Global.navigatorKey.currentContext;
          if(context != null && context.mounted){
            var value =  MSXLocalizationUtils.getString(context,e.mc,args:  maList);
            String subtitle = "";
            if (kDebugMode) {
              subtitle = e.requestOptions.path;
            }
            XCMToast.error(value, subtitle: subtitle);
          }
          break;
        default:
          String subtitle = "";
          if (kDebugMode) {
            subtitle = e.requestOptions.path;
          }
          XCMToast.error(e.message, subtitle: subtitle);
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
            requestOptions: response.requestOptions, code: "401", reason: "unauthorized");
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
          reason: response.toString());
    } else if (response.statusCode == 401 || response.statusCode == 302) {
      logger.d(response);
      throw MSXJCBizError.unauthorized(
          requestOptions: response.requestOptions,
          code: response.statusCode.toString(),
          reason: "unauthorized");
    } else {
      logger.d(response);
      throw MSXJCBizError.other(
        // 其他 报错
          requestOptions: response.requestOptions,
          code: response.statusCode.toString(),
          reason: response.toString());
    }
  }
}