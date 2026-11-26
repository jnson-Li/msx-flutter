import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_validator.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'support/anti_phishing_test_support.dart';

void main() {
  initAntiPhishingTestEnv();

  group('防钓鱼码校验与遮罩纯逻辑', () {
    test('示例常量合法且长度为 4-20', () {
      expect(kAntiPhishingExampleCode, 'MSX387462');
      expect(isAntiPhishingCodeValid(kAntiPhishingExampleCode), isTrue);
    });

    test('长度与字符集校验边界', () {
      expect(isAntiPhishingCodeValid('abcd'), isTrue);
      expect(isAntiPhishingCodeValid('MSX387462'), isTrue);
      expect(isAntiPhishingCodeValid('12345678901234567890'), isTrue);

      expect(isAntiPhishingLengthValid(''), isFalse);
      expect(isAntiPhishingCharsetValid(''), isFalse);
      expect(isAntiPhishingCodeValid(''), isFalse);

      // 小于 4 个字符或超过 20 个字符拒绝
      expect(isAntiPhishingLengthValid('abc'), isFalse);
      expect(isAntiPhishingCharsetValid('abc'), isTrue);
      expect(isAntiPhishingCodeValid('abc'), isFalse);
      expect(isAntiPhishingLengthValid('123456789012345678901'), isFalse);
      expect(isAntiPhishingCodeValid('123456789012345678901'), isFalse);

      // 特殊字符、空格、中文拒绝
      expect(isAntiPhishingCodeValid('ab 12'), isFalse);
      expect(isAntiPhishingCodeValid('ab@12'), isFalse);
      expect(isAntiPhishingCodeValid('测试12'), isFalse);
    });

    test('遮罩格式保留首位与4个星号', () {
      expect(maskAntiPhishingCode('w12345'), 'w****');
      expect(maskAntiPhishingCode('a'), 'a****');
      expect(maskAntiPhishingCode('  '), '');
    });
  });

  group('枚举与接口契约', () {
    test('业务类型枚举与现有 xcard 不冲突，且路由参数可精确还原', () {
      expect(MSXFaBizType.setAntiPhishingCode.value, '21');
      expect(MSXFaBizType.setAntiPhishingCode.codeType, 'USER_2011');
      expect(MSXFaBizType.updateAntiPhishingCode.value, '22');
      expect(MSXFaBizType.updateAntiPhishingCode.codeType, 'USER_2012');
      expect(MSXFaBizType.fromString('21'), MSXFaBizType.xcard);
      expect(MSXFaBizType.xcard.codeType, isNull);

      expect(MSXFaBizType.setAntiPhishingCode.isAntiPhishingFlow, isTrue);
      expect(MSXFaBizType.updateAntiPhishingCode.isAntiPhishingFlow, isTrue);
      expect(MSXFaBizType.xcard.isAntiPhishingFlow, isFalse);

      expect(
        MSXFaBizType.fromRouteParams(name: 'setAntiPhishingCode', value: '21'),
        MSXFaBizType.setAntiPhishingCode,
      );
      expect(
        MSXFaBizType.fromRouteParams(name: 'xcard', value: '21'),
        MSXFaBizType.xcard,
      );
      expect(MSXFaBizType.fromRouteParams(value: '21'), MSXFaBizType.xcard);
    });

    test('setAntiFishingCode 与 updateAntiFishingCode 请求路径和参数正确', () async {
      final http = FakeAntiPhishingHttp();
      addTearDown(http.dispose);
      final repo = MSXSecurityCenterRepository(request: MSXRequest());

      await repo.setAntiFishingCode(
        antiFishingCode: 'MSX387',
        faCheckId: 'chk-1',
        faResultId: 'res-1',
      );
      await repo.updateAntiFishingCode(
        antiFishingCode: 'Abc123',
        faCheckId: 'chk-2',
        faResultId: 'res-2',
      );

      expect(http.requests, hasLength(2));
      expect(http.requests[0].method, 'POST');
      expect(http.requests[0].path, '/ex/user/user/fa/item/setAntiFishingCode');
      expect(http.requests[0].data, {
        'antiFishingCode': 'MSX387',
        'faCheckId': 'chk-1',
        'faResultId': 'res-1',
      });
      expect(http.requests[1].method, 'POST');
      expect(
          http.requests[1].path, '/ex/user/user/fa/item/updateAntiFishingCode');
      expect(http.requests[1].data, {
        'antiFishingCode': 'Abc123',
        'faCheckId': 'chk-2',
        'faResultId': 'res-2',
      });
    });
  });
}
