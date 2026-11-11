import 'dart:async';

import 'package:msx/msx_invitation/msx_partner_console/msx_console_data_sources.dart';

/// 合伙人后台目录下的测试默认使用示例数据源，挂载页面时不会请求真实接口。
/// 需要验证接口实现的测试直接构造 Remote 数据源并注入假的请求对象。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  MSXConsoleDataSources.useMock();
  await testMain();
}
