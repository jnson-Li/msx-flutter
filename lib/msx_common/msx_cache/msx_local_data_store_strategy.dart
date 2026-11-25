import 'package:msx/msx_untils/msx_mmkv_util.dart';


class MSXLocalDataStoreStrategy {

  /// 获取存储过期时长的key
  static String _getExpiryTimeKey(String key) {
    return "${key}_expiry_time";
  }

  /// 存储字符串
  /// cacheDuration 存储时长
  static Future<void> setString(String key, String value, Duration cacheDuration) async {


    final expiryTime = DateTime.now().add(cacheDuration).millisecondsSinceEpoch;
    await MSXMMKVUtil.setString(key, value);
    await MSXMMKVUtil.setInt(
      _getExpiryTimeKey(key), expiryTime,
    );
  }

  /// 获取字符串
  static Future<String?> getString(String key) async {



    final expiryTime = MSXMMKVUtil.getInt(_getExpiryTimeKey(key));

    if (expiryTime == null || DateTime.now().millisecondsSinceEpoch > expiryTime) {
      // Data is expired or does not exist
      MSXMMKVUtil.remove(key);
      return null;
    }

    return MSXMMKVUtil.getString(key);
  }
}