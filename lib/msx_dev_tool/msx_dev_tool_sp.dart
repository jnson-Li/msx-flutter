import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:msx/msx_dev_tool/msx_environment_switch.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';

const String _jcEnvKey = 'jc_env';
const String _apiPipIdKey = 'api_pip_id';
const String _proxyIpKey = 'proxy_ip';
const String _proxyPortKey = 'proxy_port';
const String _devToolOpenKey = 'dev_tool_open';
const String _lastLoadedPackageBuildKey = 'last_loaded_package_build';

/// 启动优先级：store 固定 prd > 新构建的包参数 > 同一构建保存值 > 包默认。
/// 完整规则与示例见 docs/DevTool环境切换与数据清理.md。
MSXEnv resolveJcEnv({
  required MSXEnv buildEnv,
  required String? cachedEnv,
  required bool packageBuildChanged,
  String? debugEnv,
  bool isDebug = false,
  bool isStorePackage = false,
}) {
  if (isStorePackage) return MSXEnv.prd;
  final packageEnv = isDebug ? _parseJcEnv(debugEnv) ?? buildEnv : buildEnv;
  if (packageBuildChanged) return packageEnv;
  return _parseJcEnv(cachedEnv) ?? packageEnv;
}

MSXEnv? _parseJcEnv(String? value) {
  switch (value?.toLowerCase()) {
    case 'develop':
      return MSXEnv.develop;
    case 'test':
      return MSXEnv.test;
    case 'pre':
      return MSXEnv.pre;
    case 'prd':
      return MSXEnv.prd;
    default:
      return null;
  }
}

/// launch / `--dart-define=ENABLE_DEVTOOL=true` 显式传入时，强制开启 DevTool，不以本地缓存覆盖。
bool resolveDevOpenConfig({
  required bool enableDevToolFromDefine,
  required bool? cachedDevOpen,
}) {
  if (enableDevToolFromDefine) {
    return true;
  }
  return cachedDevOpen ?? true;
}

Future<void> loadJcEnv() async {
  const debugEnv = String.fromEnvironment('MSXEnv', defaultValue: '');
  const legacyDebugEnv = String.fromEnvironment('MCMEnv', defaultValue: '');
  const isStorePackage =
      String.fromEnvironment('MSX_PACKAGE_PURPOSE', defaultValue: '') == 'store';
  final buildEnv = jcEnv;
  final cachedEnv = MSXMMKVUtil.getString(_jcEnvKey);
  final packageInfo = await PackageInfo.fromPlatform();
  const debugBuildIdentity = String.fromEnvironment('MSX_LOCAL_BUILD_SEQUENCE');
  final packageIdentity =
      '${packageInfo.version}+${packageInfo.buildNumber}:${buildEnv.name}:${kDebugMode ? debugBuildIdentity : ""}';
  final lastPackageIdentity =
      MSXMMKVUtil.getString(_lastLoadedPackageBuildKey);
  final packageBuildChanged = lastPackageIdentity != packageIdentity;
  var resolved = resolveJcEnv(
    buildEnv: buildEnv,
    cachedEnv: cachedEnv,
    packageBuildChanged: packageBuildChanged,
    debugEnv: debugEnv.isNotEmpty ? debugEnv : legacyDebugEnv,
    isDebug: kDebugMode,
    isStorePackage: isStorePackage,
  );
  // 原生在 SDK 初始化前按构建身份解析：新构建用包参数，同一构建恢复保存值。
  // 正式商店包不接受手动覆盖；移动端以原生构建身份为准。
  if (Platform.isIOS || Platform.isAndroid) {
    final native = await MSXEnvironmentSwitch.nativeState();
    resolved = MSXEnv.values.firstWhere((env) => env.name == native['environment']);
    await MSXEnvironmentSwitch.completeStartup(resolved);
  }
  jcEnv = resolved;
  // 新版本包首次启动时同步持久化包环境；相同版本的 DevTool 改动仍可恢复。
  if (!isStorePackage) {
    if (packageBuildChanged) {
      await saveJcEnv(environment: jcEnv);
    }
    MSXMMKVUtil.setString(_lastLoadedPackageBuildKey, packageIdentity);
  }
}

Future<void> saveJcEnv({MSXEnv? environment}) async {
  String envStr;
  switch (environment ?? jcEnv) {
    case MSXEnv.develop:
      envStr = 'develop';
      break;
    case MSXEnv.test:
      envStr = 'test';
      break;
    case MSXEnv.pre:
      envStr = 'pre';
      break;
    case MSXEnv.prd:
      envStr = 'prd';
      break;
  }

   MSXMMKVUtil.setString(_jcEnvKey, envStr);
}



void loadProxyConfig()  {

  MSXDevToolConfig.proxyIp = MSXMMKVUtil.getString(_proxyIpKey) ?? '';
  MSXDevToolConfig.proxyPort = MSXMMKVUtil.getString(_proxyPortKey) ?? '';
}

void saveProxyConfig()  {

  if (MSXDevToolConfig.proxyIp.isNotEmpty && MSXDevToolConfig.proxyPort.isNotEmpty) {
    MSXMMKVUtil.setString(_proxyIpKey, MSXDevToolConfig.proxyIp);
    MSXMMKVUtil.setString(_proxyPortKey, MSXDevToolConfig.proxyPort);
  } else if(MSXDevToolConfig.proxyIp.isEmpty && MSXDevToolConfig.proxyPort.isEmpty){
    MSXMMKVUtil.setString(_proxyIpKey, MSXDevToolConfig.proxyIp);
    MSXMMKVUtil.setString(_proxyPortKey, MSXDevToolConfig.proxyPort);
  }
}

void loadPipConfig()  {

  MSXDevToolConfig.pipId =  MSXMMKVUtil.getString(_apiPipIdKey) ?? '';
}

void savePipConfig()  {

   MSXMMKVUtil.setString(_apiPipIdKey, MSXDevToolConfig.pipId);
}

void saveDevOpenConfig()  {

   MSXMMKVUtil.setBool(_devToolOpenKey, MSXDevToolConfig.devOpen);
}

void loadDevOpenConfig() {
  const enableDevTool =
      bool.fromEnvironment('ENABLE_DEVTOOL', defaultValue: false);
  MSXDevToolConfig.setDevOpenForCurrentRun(resolveDevOpenConfig(
    enableDevToolFromDefine: enableDevTool,
    cachedDevOpen: MSXMMKVUtil.getBool(_devToolOpenKey),
  ));
}
