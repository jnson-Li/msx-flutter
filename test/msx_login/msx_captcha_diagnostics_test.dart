import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_captcha_diagnostics.dart';

void main() {
  // 正常开关可读，未知字段与嵌套数据也必须脱敏，不能只保护 sdkKey。
  test('极验配置日志保留开关但不泄露字段值', () {
    for (final enabled in [true, false]) {
      final response = {
        'enabled': enabled,
        'sdkKey': 'fixture-secret',
        'token': 'fixture-secret',
        'extra': {'certificate': 'fixture-secret'}
      };
      final logged = msxCaptchaResponseForLog(response);
      expect((logged['response'] as Map)['enabled'], enabled);
      expect(jsonEncode(logged), isNot(contains('fixture-secret')));
      expect(((logged['response'] as Map)['sdkKey'] as Map)['length'], 14);
      expect(response['sdkKey'], 'fixture-secret');
    }
  });

  test('空配置、空 Key、异常响应也可安全记录', () {
    expect(msxCaptchaResponseForLog(null)['responsePresent'], isFalse);
    expect(jsonEncode(msxCaptchaResponseForLog('fixture-secret')),
        isNot(contains('fixture-secret')));
    final logged =
        msxCaptchaResponseForLog({'sdkKey': '', 'enabled': 'fixture-secret'});
    expect(((logged['response'] as Map)['sdkKey'] as Map)['length'], 0);
    expect(jsonEncode(logged), isNot(contains('fixture-secret')));
  });
}
