import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error_debug.dart';

void main() {
  // 三种业务错误字段都可携带错误键，不能只检查数字业务码。
  test('Debug 下匹配 code、message 或 mc 中的 invalid_symbol', () {
    for (final field in ['code', 'message', 'mc']) {
      expect(
        msxShouldBreakOnInvalidSymbol(
          isDebug: true,
          code: field == 'code' ? 'invalid_symbol' : '1001',
          message: field == 'message' ? 'invalid_symbol' : '',
          mc: field == 'mc' ? 'invalid_symbol' : '',
        ),
        isTrue,
        reason: field,
      );
    }
  });

  test('非 Debug 构建即使命中也不暂停', () {
    expect(
      msxShouldBreakOnInvalidSymbol(
        isDebug: false,
        code: 'invalid_symbol',
        message: 'invalid_symbol',
        mc: 'invalid_symbol',
      ),
      isFalse,
    );
  });

  test('兼容本地化键的分隔符转换', () {
    for (final value in ['invalid-symbol', 'invalid/symbol']) {
      expect(
        msxShouldBreakOnInvalidSymbol(
          isDebug: true,
          code: '',
          message: value,
          mc: '',
        ),
        isTrue,
      );
    }
  });

  test('空字段、其他错误和仅包含该键的描述不暂停', () {
    for (final value in [
      '',
      'invalid_amount',
      'invalid_symbol_extra',
      'request failed: invalid_symbol'
    ]) {
      expect(
        msxShouldBreakOnInvalidSymbol(
          isDebug: true,
          code: value,
          message: value,
          mc: value,
        ),
        isFalse,
        reason: value,
      );
    }
  });
}
