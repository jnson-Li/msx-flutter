import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;

/// 判断是否有网络
Future<bool> isNetworkAvailable() async {
  // 先判断是否有连接
  var connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) {
    return false;
  }

  // 通过 socket 类尝试连接到常用的公共 DNS 服务器，验证实际的互联网连接
  List<String> addresses = [
    '223.5.5.5', 
    '119.29.29.29',
    '1.1.1.1',
    '8.8.8.8',
  ];

  for (var address in addresses) {
    try {
      final socket = await Socket.connect(address, 80, timeout: const Duration(seconds: 1));
      socket.destroy();
      return true;
    } catch (e) {
      e.toString();
      continue;
    }
  }

  return false; // 如果所有请求都失败，则网络不可用
}

/// 判断一个域名是否可以连接
Future<bool> pingDomain(String domain) async {
  try {
    final addresses = await InternetAddress.lookup(domain);
    if (addresses.isNotEmpty && addresses[0].rawAddress.isNotEmpty) {
      return true;
    }
  } catch (e) {
    // ignore
  }
  return false;
}

/// 判断一个 ws url 是否可以连接
Future<bool> checkWsUrl(String wsUrl) async {
  try {
    final websocket = await WebSocket.connect(wsUrl);
    await websocket.close();
    return true;
  } catch (e) {
    return false;
  }
}

/// 获取线路延迟
Future<int> getRequestUrlLatency(String url) async {
  final stopwatch = Stopwatch()..start();
  try {
    final request = await http.get(Uri.parse(url));
    if (request.statusCode == 200) {
      stopwatch.stop();
      return stopwatch.elapsedMilliseconds;
    }
  } catch (e) {
    return -1; // 如果请求失败，返回 -1
  }
  return -1;
}

/// 获取websocket延迟
Future<int> getWebsocketConnectLatency(String wsUrl) async {
  final stopwatch = Stopwatch()..start();
  try {
    final websocket = await WebSocket.connect(wsUrl);
    stopwatch.stop();
    await websocket.close();
    return stopwatch.elapsedMilliseconds;
  } catch (e) {
    return -1; // 如果ping失败，返回 -1
  }
}
