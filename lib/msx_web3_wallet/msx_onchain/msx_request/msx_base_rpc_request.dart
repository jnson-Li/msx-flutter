import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_curl_dio_interceptor.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:wallet_core/onchain/request/base_rpc_request.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/main.dart';

class MSXRpcRequest extends BaseRpcRequest {

  static MSXRpcRequest? _instance;

  factory MSXRpcRequest() {
    _instance ??= MSXRpcRequest.internal();
    return _instance!;
  }

  MSXRpcRequest.internal() : super.internal() {
    var options = BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30));
    dio = Dio(options);
    dio.httpClientAdapter = _createNetworkAdapter();
    dio.interceptors.add(MSXCurlLoggerDioInterceptor(
        printOnSuccess: true, convertFormData: true));
    if (kDebugMode || kProfileMode || kEnableDevTool) {
      // Collector 仅 implements Interceptor，使用包装器保证 Dio 错误链正常执行。
      final collector = ManaDioCollector();
      dio.interceptors.add(InterceptorsWrapper(
        onRequest: (o, h) => collector.onRequest(o, h),
        onResponse: (r, h) => collector.onResponse(r, h),
        onError: (e, h) => collector.onError(e, h),
      ));
    }
  }

  // RPC 与主 API 使用相同代理及证书策略，不改变链选择和交易参数。
  HttpClientAdapter _createNetworkAdapter() => msxCreateNetworkAdapter(
    manualProxy: () => msxParseProxy(
      MSXDevToolConfig.proxyIp, MSXDevToolConfig.proxyPort),
  );

  void configProxy() {
    dio.httpClientAdapter.close(force: false);
    dio.httpClientAdapter = _createNetworkAdapter();
  }

  void resetProxy() => configProxy();
}
