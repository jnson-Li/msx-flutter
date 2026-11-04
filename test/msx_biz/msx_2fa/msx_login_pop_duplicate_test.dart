import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';

void main() {
  group('shouldSkipDuplicateLoginPop', () {
    test('栈顶仍是登录发起页（如 H5 WebView）时跳过重复 pop', () {
      expect(
        shouldSkipDuplicateLoginPop(
          lastLandingPath: '/webview',
          currentTopPath: '/webview',
        ),
        isTrue,
      );
    });

    test('栈顶是本地认证设置等收尾页面时正常 pop', () {
      expect(
        shouldSkipDuplicateLoginPop(
          lastLandingPath: '/webview',
          currentTopPath: '/local_auth_set',
        ),
        isFalse,
      );
    });

    test('没有记录过登录页退栈时不跳过', () {
      expect(
        shouldSkipDuplicateLoginPop(
          lastLandingPath: null,
          currentTopPath: '/webview',
        ),
        isFalse,
      );
    });
  });
}
