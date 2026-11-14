import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_env_config.dart';

import 'msx_web_game_models.dart';

/// WebGame（开放平台第三方 H5）的环境配置。
///
/// 开放平台接口与 App 其他接口使用同一个域名（当前线路的 appHost），
/// 路径前缀为 `/open-api`。

/// AI 量化入口在各环境对应的开放平台应用与 H5 地址。
class MSXWebGameEntry {
  const MSXWebGameEntry({
    required this.appId,
    required this.uri,
    this.theme = 'dark',
  });

  final String appId;
  final String uri;
  final String theme;
}

const MSXWebGameEntry kAiQuantProdEntry = MSXWebGameEntry(
  appId: 'app_agent_dgw3l3',
  uri: 'https://agent.quantpic.com/',
);

const MSXWebGameEntry kAiQuantTestEntry = MSXWebGameEntry(
  appId: 'app_dgw3l3',
  uri: 'https://hcagents.test9529.xyz/',
);

/// 当前是否连接正式环境，与 RN 的 `isProductionApiEnv` 对应，仅 `prd` 视为正式。
bool isWebGameProductionEnv() => jcEnv == MSXEnv.prd;

/// 当前环境的 AI 量化入口参数。
MSXWebGameEntry resolveAiQuantEntry({bool? isProduction}) {
  return (isProduction ?? isWebGameProductionEnv())
      ? kAiQuantProdEntry
      : kAiQuantTestEntry;
}

/// 开放平台 base（不含 `/open-api`、不带结尾斜杠）：使用当前项目线路的域名。
///
/// [appHost] 仅用于测试注入，默认读取 [MSXLineSwitchManager] 的当前线路。
String resolveWebGameEnvApiBase({String? appHost}) {
  final host = appHost ?? MSXLineSwitchManager().currentLine.appHost;
  return 'https://$host';
}

/// 用开放平台 base 生成接口配置。
MSXOpenPlatformConfig buildOpenPlatformConfig(String apiBase) {
  return MSXOpenPlatformConfig(baseUrl: '$apiBase/open-api');
}
