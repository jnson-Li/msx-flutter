import 'dart:io';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// WebGame 请求所需的设备、语言和登录态信息，对应 RN 的 `getDeviceInfo` 与 `getLanguageId`。

/// 当前 App 语言对应的开放平台语言码：简体中文为 `zh`，繁体中文为 `zh_TW`，其余沿用 App 语言码。
String resolveWebGameLanguageId() {
  final lang = MSXAppInfoManager().appInfo?.lang;
  if (lang == 'zh_CN') return 'zh';
  if (lang == 'zh_TW') return 'zh_TW';
  if (lang != null && lang.isNotEmpty) return lang;
  return 'en';
}

/// HTTP 头只允许 ISO-8859-1，包含其他字符时整体编码，避免请求在发送前抛出异常。
String _toHeaderSafe(String value) {
  final cleaned = value.replaceAll(RegExp(r'[\r\n]'), '');
  final isLatin1 = cleaned.codeUnits.every((unit) => unit < 256);
  return isLatin1 ? cleaned : Uri.encodeComponent(cleaned);
}

/// 开放平台请求头：设备信息与语言。
Future<Map<String, String>> buildWebGameDeviceHeaders() async {
  final info = MSXAppInfoManager().appInfo;
  final channel = info?.appChannel;
  final userAgent = info?.userAgent;
  return {
    if (userAgent != null && userAgent.isNotEmpty)
      'User-Agent': _toHeaderSafe(userAgent),
    'my-stonks-channel': _toHeaderSafe(
      channel == null || channel.isEmpty ? 'appstore' : channel,
    ),
    'my-stonks-version': _toHeaderSafe(info?.versionName ?? ''),
    'my-stonks-platform': Platform.isIOS ? 'ios' : 'android',
    'my-stonks-device-id': _toHeaderSafe(info?.deviceId ?? ''),
    'my-stonks-lang': resolveWebGameLanguageId(),
  };
}

/// 当前登录用户的 token，作为开放平台的 `session`；未登录时为空串。
///
/// 该值只用于请求体，不得写入日志。
String currentWebGameSession() {
  return MSXUserInfoManager().getUserInfo()?.token ?? '';
}
