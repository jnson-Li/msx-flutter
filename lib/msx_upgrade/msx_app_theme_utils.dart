import 'package:mmkv/mmkv.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';

class MSXAppThemeUtils {
  // 保存主题设置到本地(是否是dark，默认是白天模式)
  Future<void> saveAppThemeToLocal(bool isDark) async {
    final mmkv = MMKV.defaultMMKV();
    await mmkv.encodeBool(MSXMmkvKeyConstants.appTheme, isDark);
  }

  // 获取本地主题
  Future<String> getAppTheme() async {
    final mmkv = MMKV.defaultMMKV();
    var isNightMode = mmkv.decodeBool(MSXMmkvKeyConstants.appTheme, defaultValue: true);
    return isNightMode == true ? "dark" : "light";
  }
}
