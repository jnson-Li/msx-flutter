import 'dart:ui';

import 'package:mmkv/mmkv.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';

class MSXAppThemeUtils {
  static const String light = 'light';
  static const String dark = 'dark';
  static const String system = 'system';
  static const Set<String> _validThemes = {light, dark, system};

  static String normalizeThemeMode(String? themeMode) {
    return _validThemes.contains(themeMode) ? themeMode! : light;
  }

  /// 将用户主题偏好解析为当前实际生效的 light/dark 主题。
  static String resolveThemeMode(
    String? themeMode, {
    required Brightness platformBrightness,
  }) {
    final normalizedThemeMode = normalizeThemeMode(themeMode);
    if (normalizedThemeMode != system) {
      return normalizedThemeMode;
    }
    return platformBrightness == Brightness.dark ? dark : light;
  }

  // 保存主题设置到本地，兜底默认 "light"
  // themeMode: "light" | "dark" | "system"
  Future<void> saveAppThemeToLocal(String themeMode) async {
    final mmkv = MMKV.defaultMMKV();
    final saved = mmkv.encodeString(
      MSXMmkvKeyConstants.appTheme,
      normalizeThemeMode(themeMode),
    );
    if (!saved) {
      throw StateError('Failed to save app theme preference');
    }
  }

  // 获取本地主题
  // 返回 "light" | "dark" | "system"
  Future<String> getAppTheme() async {
    final mmkv = MMKV.defaultMMKV();
    var themeMode = mmkv.decodeString(MSXMmkvKeyConstants.appTheme);

    // 兼容旧版本布尔值存储
    if (themeMode == null || themeMode.isEmpty) {
      var isNightMode = mmkv.decodeBool(
        MSXMmkvKeyConstants.appTheme,
        defaultValue: false,
      );
      return isNightMode ? dark : light;
    }

    return normalizeThemeMode(themeMode);
  }

  // 已废弃:兼容旧版本,保存主题设置到本地(是否是dark，默认是白天模式)
  @Deprecated('Use saveAppThemeToLocal(String themeMode) instead')
  Future<void> saveAppThemeToLocalBool(bool isDark) async {
    await saveAppThemeToLocal(isDark ? dark : light);
  }
}
