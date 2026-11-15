import 'package:msx/msx_env_config.dart';

import 'msx_web_game_models.dart';

/// WebGame（开放平台第三方 H5）的环境配置。
///
/// 开放平台接口地址按环境区分，均为固定地址、不随线路变化：
/// - 非正式环境（develop / test / pre）：[kWebGameTestOpenPlatformBaseUrl]；
/// - 正式环境：[kWebGameProdOpenPlatformBaseUrl]。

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

/// 非正式环境的开放平台 base（含路径前缀，不带结尾斜杠）。
const String kWebGameTestOpenPlatformBaseUrl =
    'https://test.test9529.xyz/open-api-dev';

/// 正式环境的开放平台 base（含路径前缀，不带结尾斜杠）。
const String kWebGameProdOpenPlatformBaseUrl =
    'https://agent.quantpic.com/open-api';

/// 开放平台 base（含路径前缀、不带结尾斜杠）：按环境返回固定地址。
///
/// [isProduction] 仅用于测试注入，默认读取当前环境。
String resolveWebGameOpenPlatformBaseUrl({bool? isProduction}) {
  return (isProduction ?? isWebGameProductionEnv())
      ? kWebGameProdOpenPlatformBaseUrl
      : kWebGameTestOpenPlatformBaseUrl;
}

/// 用开放平台 base（含路径前缀）生成接口配置。
MSXOpenPlatformConfig buildOpenPlatformConfig(String baseUrl) {
  return MSXOpenPlatformConfig(baseUrl: baseUrl);
}
