import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

/// 合伙人点击「合伙人管理后台」后的处理方式。
enum MSXPartnerAdminEntryAction {
  /// 打开原生合伙人后台
  openConsole,

  /// 提示前往 Web 端使用后台
  showWebOnlyHint,

  /// 非合伙人，继续走申请流程
  applyFlow,
}

/// 原生合伙人后台入口开关。
///
/// 后台页面目前使用 Mock 数据，只在调试包和测试环境开放，正式环境保持原提示，
/// 避免线上用户看到示例数据。接入真实接口后再放开。
class MSXPartnerConsoleFeature {
  MSXPartnerConsoleFeature._();

  static bool get enabled => isEnabledFor(
        isDebug: kDebugMode,
        envMode: MSXAppInfoManager().appInfo?.envMode,
      );

  static bool isEnabledFor({required bool isDebug, String? envMode}) {
    return isDebug || envMode == 'test';
  }

  static MSXPartnerAdminEntryAction resolveAction({
    required bool isPartner,
    bool? consoleEnabled,
  }) {
    if (!isPartner) {
      return MSXPartnerAdminEntryAction.applyFlow;
    }
    return (consoleEnabled ?? enabled)
        ? MSXPartnerAdminEntryAction.openConsole
        : MSXPartnerAdminEntryAction.showWebOnlyHint;
  }
}
