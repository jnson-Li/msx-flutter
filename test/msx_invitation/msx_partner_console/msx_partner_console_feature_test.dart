import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_feature.dart';

void main() {
  group('原生合伙人后台开关', () {
    test('调试包始终开放', () {
      expect(
        MSXPartnerConsoleFeature.isEnabledFor(isDebug: true, envMode: 'prod'),
        isTrue,
      );
    });

    test('测试环境的发布包开放', () {
      expect(
        MSXPartnerConsoleFeature.isEnabledFor(isDebug: false, envMode: 'test'),
        isTrue,
      );
    });

    test('正式环境发布包和未知环境关闭', () {
      expect(
        MSXPartnerConsoleFeature.isEnabledFor(isDebug: false, envMode: 'prod'),
        isFalse,
      );
      expect(MSXPartnerConsoleFeature.isEnabledFor(isDebug: false), isFalse);
    });
  });

  group('合伙人管理后台入口', () {
    test('合伙人且开关打开时进入原生后台', () {
      expect(
        MSXPartnerConsoleFeature.resolveAction(
          isPartner: true,
          consoleEnabled: true,
        ),
        MSXPartnerAdminEntryAction.openConsole,
      );
    });

    test('合伙人且开关关闭时保留前往 Web 端的提示', () {
      expect(
        MSXPartnerConsoleFeature.resolveAction(
          isPartner: true,
          consoleEnabled: false,
        ),
        MSXPartnerAdminEntryAction.showWebOnlyHint,
      );
    });

    test('非合伙人不受开关影响，继续走申请流程', () {
      for (final enabled in [true, false]) {
        expect(
          MSXPartnerConsoleFeature.resolveAction(
            isPartner: false,
            consoleEnabled: enabled,
          ),
          MSXPartnerAdminEntryAction.applyFlow,
        );
      }
    });
  });
}
