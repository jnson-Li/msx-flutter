import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

class MSXAppInfo {
  MSXAppInfo({
    this.themeMode,
    this.lang,
    this.rootHost,
    this.envMode,
    this.currency,
    this.versionName,
    this.versionCode,
    this.packageId,
    this.deviceId,
    this.deviceName,
    this.userAgent,
    this.appChannel,
    this.clientCode,
    this.os,
    this.wwwHost,
    this.wwwHostCN,
    this.streamHost,
    this.fstreamHost,
    this.decimalSeparator,
    this.groupingSeparator,
  });

  // 主题
  String? themeMode;

  // 语言
  String? lang;

  // 线路
  String? rootHost;

  //网络环境
  String? envMode;

  //显示的币种
  String? currency;

  String? versionName;

  String? versionCode;

  String? packageId;

  String? deviceId;

  String? deviceName;

  String? userAgent;

  String? appChannel;

  String? clientCode;

  String? os;

  String? wwwHost;

  String? wwwHostCN;

  /// 现货 ws host 配置
  String? streamHost;

  /// 合约 ws host 配置
  String? fstreamHost;

  /// 小数位分隔符
  String? decimalSeparator;

  /// 千分位分隔符
  String? groupingSeparator;

  Object encode() {
    return <Object?>[
      themeMode,
      lang,
      rootHost,
      envMode,
      currency,
      versionName,
      versionCode,
      packageId,
      deviceId,
      deviceName,
      userAgent,
      appChannel,
      clientCode,
      os,
      wwwHost,
      wwwHostCN,
      streamHost,
      fstreamHost,
      decimalSeparator,
      groupingSeparator,
    ];
  }
}

class MSXAppInfoUtils {
  Future<MSXAppInfo?> getAppInfo() async {
    final savedThemeMode = await MSXAppThemeUtils().getAppTheme();
    // appInfo 始终保存实际生效主题，用户的 system 偏好单独保留在 MMKV。
    final themeMode = MSXAppThemeUtils.resolveThemeMode(
      savedThemeMode,
      platformBrightness:
          SchedulerBinding.instance.platformDispatcher.platformBrightness,
    );
    String language = await MSXLocalizationUtils().getCurrentLan();

    // 获取应用版本信息
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    String versionName = packageInfo.version;
    String versionCode = packageInfo.buildNumber;
    String packageId = packageInfo.packageName;

    // 获取设备信息
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    String deviceId = await _getDeviceId(deviceInfo);
    String deviceName = await _getDeviceName();

    // 获取环境和渠道信息
    String envMode = await _getFlutterEnv();
    String appChannel = await _getAppChannel();

    // 用户代理
    final userAgent = buildMsxUserAgent(
      packageName: packageInfo.packageName,
      version: versionName,
      isAndroid: Platform.isAndroid,
    );

    // 分隔符
    String currencyDecimalSeparator = NumberFormat
        .simpleCurrency()
        .symbols
        .DECIMAL_SEP;
    String groupingSeparator = NumberFormat
        .simpleCurrency()
        .symbols
        .GROUP_SEP;

    return MSXAppInfo(
      themeMode: themeMode,
      lang: language,
      envMode: envMode,
      versionName: versionName,
      versionCode: versionCode,
      packageId: packageId,
      deviceId: deviceId,
      deviceName: deviceName,
      userAgent: userAgent,
      appChannel: appChannel,
      clientCode: deviceId,
      wwwHost: MSXNetworkLine().appHost,
      wwwHostCN:MSXNetworkLine().chainWssUrl,
      streamHost: MSXNetworkLine().spotWs,
      fstreamHost: MSXNetworkLine().futureWs,
      os: Platform.isAndroid ? 'Android' : 'ios',
      decimalSeparator: currencyDecimalSeparator,
      groupingSeparator: groupingSeparator,
    );
  }
}

/// 保持既有 UA 字段顺序，仅使用 MSX 品牌标识，供请求头与 H5 识别客户端。
String buildMsxUserAgent({
  required String packageName,
  required String version,
  required bool isAndroid,
}) {
  final os = isAndroid ? 'android' : 'ios';
  return 'ex/$version($packageName;$os $version;com.msx.app;Flutter)';
}

String? _cachedAndroidDeviceId;
bool _androidDeviceIdPersisted = false;

@visibleForTesting
void resetCachedAndroidDeviceIdForTesting() {
  _cachedAndroidDeviceId = null;
  _androidDeviceIdPersisted = false;
}

String? _defaultReadAndroidDeviceId(String key) {
  if (!MSXMMKVUtil.isInitialized) return null;
  return MSXMMKVUtil.getString(key);
}

bool _defaultWriteAndroidDeviceId(String key, String value) {
  if (!MSXMMKVUtil.isInitialized) return false;
  return MSXMMKVUtil.setString(key, value);
}

/// 解析或生成 Android 安装级持久化设备标识（UUID v4），替代会跨设备碰撞的 Build.ID。
String resolveAndroidDeviceId({
  String? Function(String key)? readStorage,
  bool Function(String key, String value)? writeStorage,
  String Function()? generateUuid,
}) {
  if (_cachedAndroidDeviceId != null && _androidDeviceIdPersisted) {
    return _cachedAndroidDeviceId!;
  }

  final reader = readStorage ?? _defaultReadAndroidDeviceId;
  final writer = writeStorage ?? _defaultWriteAndroidDeviceId;
  final generator = generateUuid ?? () => const Uuid().v4();

  String stored = '';
  try {
    stored = (reader(MSXMmkvKeyConstants.kAndroidDeviceIdKey) ?? '').trim();
  } catch (error) {
    logger.w('Read Android deviceId failed: type=${error.runtimeType}');
  }
  if (stored.isNotEmpty) {
    _cachedAndroidDeviceId = stored;
    _androidDeviceIdPersisted = true;
    return stored;
  }

  final existing = _cachedAndroidDeviceId?.trim() ?? '';
  final generated = existing.isNotEmpty ? existing : generator().trim();
  final resolved = generated.isNotEmpty ? generated : const Uuid().v4();
  _cachedAndroidDeviceId = resolved;
  try {
    _androidDeviceIdPersisted =
        writer(MSXMmkvKeyConstants.kAndroidDeviceIdKey, resolved);
  } catch (error) {
    _androidDeviceIdPersisted = false;
    logger.w('Persist Android deviceId failed: type=${error.runtimeType}');
  }
  return resolved;
}

// 获取设备 ID
Future<String> _getDeviceId(DeviceInfoPlugin deviceInfo) async {
  if (Platform.isAndroid) {
    return resolveAndroidDeviceId();
  } else {
    // iOS设备处理
    IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    return iosInfo.identifierForVendor ?? 'unknown';
  }
}

// 获取设备名称
Future<String> _getDeviceName() async {
  DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
  String deviceName = "--";
  String deviceVersion = "--";

  if (Platform.isAndroid) {
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    deviceName = androidInfo.brand;
  } else if (Platform.isIOS) {
    IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    deviceName = iosInfo.localizedModel;
  }

  if (Platform.isAndroid) {
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    deviceVersion = androidInfo.version.release;
  } else if (Platform.isIOS) {
    IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    deviceVersion = iosInfo.systemVersion;
  }
  return "$deviceName $deviceVersion";
}

// 获取环境模式（这里假设是环境变量，你可以根据需要修改）
Future<String> _getFlutterEnv() async {
  // 返回一个假设的环境模式值
  return jcEnv.name;
}

// 获取应用渠道（可以根据构建配置来获取渠道，通常通过 build flavor 区分）
Future<String> _getAppChannel() async {
  if (Platform.isAndroid) {
    final packageInfo = await PackageInfo.fromPlatform();
    return resolveAppChannel(
      isAndroid: true,
      installerStore: packageInfo.installerStore,
    );
  } else {
    return resolveAppChannel(isAndroid: false, isIOS: Platform.isIOS);
  }
}

/// iOS 以构建配置区分分发渠道，Android 以实际安装来源区分。
String resolveAppChannel({
  required bool isAndroid,
  bool isIOS = false,
  String packagePurpose = const String.fromEnvironment('MSX_PACKAGE_PURPOSE'),
  bool isTestFlight = const bool.fromEnvironment('MSX_IOS_TESTFLIGHT'),
  String? installerStore,
}) {
  if (isIOS && packagePurpose == 'store') return 'apple-store';
  if (isIOS && isTestFlight) return 'testflight';
  if (isIOS && packagePurpose == 'internal') return 'AdHoc';
  if (!isAndroid) return 'ipa';
  return installerStore?.toLowerCase() == 'com.android.vending'
      ? 'google-play'
      : 'exApk';
}
