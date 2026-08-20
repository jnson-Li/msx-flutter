import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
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
    dio.httpClientAdapter = Http2Adapter(
      ConnectionManager(
          idleTimeout: const Duration(seconds: 100)), // 管理连接复用
    );
    dio.interceptors.add(MSXCurlLoggerDioInterceptor(
        printOnSuccess: true, convertFormData: true));
    if (kDebugMode || kProfileMode || kEnableDevTool) {
      dio.interceptors.add(ManaDioCollector());
      configProxy();
    }
  }

  void configProxy() {
    // Dio 6.x 计划让你通过继承 IOHttpClientAdapter 并重写 createHttpClient 实现自定义代理。
    // 但目前（5.x）直接重写 createHttpClient 会报错（如你前面遇到的），所以只能用 onHttpClientCreate。
    if (MSXDevToolConfig.proxyIp.isNotEmpty) {
      final adapter = IOHttpClientAdapter();
      adapter.onHttpClientCreate = (HttpClient client) {
        client.findProxy = (uri) {
          //Mac IP 和 Charles/Proxyman 端口
          return "PROXY ${MSXDevToolConfig.proxyIp}:${MSXDevToolConfig.proxyPort};";
        };
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
        return client;
      };

      dio.httpClientAdapter = adapter;
    }
  }

  void resetProxy() {
    final adapter = IOHttpClientAdapter();
    dio.httpClientAdapter = adapter;
  }
}
