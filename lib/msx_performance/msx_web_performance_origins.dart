import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_config.dart';

/// 只用于性能路径兜底，不授予导航、Cookie 或桥权限。按当前线路/环境读取，
/// 不以用户打开的 URL 或第三方 WebGame 配置作为信任依据。
Iterable<String> msxWebPerformanceTrustedOrigins() {
  final line = MSXLineSwitchManager();
  final agent = MSXAgentCenterConfig.h5BaseUrl();
  return [
    line.h5BaseUrl,
    line.appBaseUrl,
    line.webWalletBaseUrl,
    'https://msx.tech',
    if (agent != null) agent,
  ];
}
