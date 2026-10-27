import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_platform_headers.dart';

void main() {
  // 未登录、已有会话、刷新及退出后的请求头均不得依赖用户信息来选择平台与租户。
  for (final os in ['ios', 'android', 'web']) {
    test('tenant and platform survive session transitions: $os', () {
      final headers = <String, dynamic>{'app-os': 'Flutter'};
      for (final loggedIn in [false, true, true, false]) {
        if (loggedIn) {
          headers['authorization'] = 'fixture';
        } else {
          headers.remove('authorization');
        }
        msxApplyPlatformHeaders(headers,
            isIOS: os == 'ios', isAndroid: os == 'android');
        expect(headers['app-os'], os);
        expect(headers['tenant-id'], '1');
        expect(headers.containsKey('authorization'), loggedIn);
      }
    });
  }
  test('explicit tenant is not overwritten', () {
    final headers = <String, dynamic>{'tenant-id': 'fixture-tenant'};
    msxApplyPlatformHeaders(headers, isIOS: true, isAndroid: false);
    expect(headers['tenant-id'], 'fixture-tenant');
  });
}
