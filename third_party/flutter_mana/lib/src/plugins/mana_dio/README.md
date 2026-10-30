# Dio网络请求调试工具 - Dio Inspector

> 记得添加网络权限。Remember to add network permissions.

## 使用 - Use

```dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';


void sendRequest() {
  Dio dio = Dio();

  /// add interceptor
  final collector = ManaDioCollector();
  // 通过 InterceptorsWrapper 转发，兼容 Dio 的拦截器链实现。
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: collector.onRequest,
    onResponse: collector.onResponse,
    onError: collector.onError,
  ));

  dio.get('https://jsonplaceholder.typicode.com/posts/1').then((response) {}).catchError((
      error) {
    debugPrint('Request failed: ${error.runtimeType}');
  });
}

void main() {
  /// add plugin
  ManaPluginManager.instance.register(ManaDio());
  runApp(ManaWidget(child: App(), enable: true));
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ElevatedButton(
        onPressed: sendRequest,
        child: const Text('Send Request'),
      ),
    );
  }
}
```

## 无响应诊断列表

- 原 `All`、HTTP 方法和 `Error` 分类继续显示有 HTTP 响应的记录。
- 新增 `No response` 分类（宿主 App 中文为“无响应”），数量随采集实时更新。
  当 `DioException.response == null` 时单独收集，包括 DNS/连接/TLS、超时、取消等失败；
  不根据这一字段推断服务端一定没有接收到请求，也不把取消误报成 DNS 故障。
- 每条记录显示请求方法、脱敏后的主机和路径、Dio 错误类型、底层异常类型、时间和耗时。
  支持升降序和忽略大小写的端点搜索。没有请求开始时间时，按失败时间排序，耗时显示 `--`。
- 不保留请求头、query、fragment、userinfo、请求体、异常原文或堆栈；路径中的身份/凭证字段、
  数字 ID、地址及长标识也做脱敏。该列表不提供原始 cURL 导出。
- 两类列表各自最多保留最近 1000 条，清空按钮同时清空。数量为当前进程内保留的记录数，
  不代表持久化的累计失败次数。
- 仅能收集进入已有 Dio 拦截器链的错误；进入 Dio 前的异常、未接入该采集器的客户端和
  WebSocket 错误不在统计范围内。原请求、异常传播和重试策略不变。
- 宿主可通过 `ManaDio.failureLabelsBuilder` 注入本地化文案；本项目文案来自五种语言的本地 ARB。
