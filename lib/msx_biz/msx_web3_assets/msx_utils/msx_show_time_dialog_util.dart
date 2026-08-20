import 'package:mmkv/mmkv.dart';

/// 按照时间自动弹窗
class MSXShowTimeDialogUtil {
  static MMKV? _mmkv;

  // 初始化 MMKV
  static Future<void> _initializeMMKV() async {
    if (_mmkv == null) {
      final rootDir = await MMKV.initialize();
      _mmkv = MMKV.defaultMMKV();
    }
  }

  //可以直接使用，自己选择时间的
  static Future<bool> shouldShowAndUpdatePopup({
    required String popupKey,
    int intervalMinutes = 1440,
  }) async {
    try {
      await _initializeMMKV();

      final lastPopupTime = _mmkv?.decodeInt(popupKey);

      // 如果从未存储过时间，或者时间为0
      if (lastPopupTime == null || lastPopupTime == 0) {
        // 存储当前时间
        await _updatePopupTime(popupKey);
        return true;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final minutesSinceLastPopup = (now - lastPopupTime) / (1000 * 60);


      // 如果超过指定间隔时间
      if (minutesSinceLastPopup >= intervalMinutes) {
        // 更新时间
        await _updatePopupTime(popupKey);
        return true;
      } else {
        return false;
      }
    } catch (_) {
      return true;
    }
  }

  // 更新弹窗时间
  static Future<void> _updatePopupTime(String popupKey) async {
    try {
      await _initializeMMKV();
      final now = DateTime.now().millisecondsSinceEpoch;
      _mmkv?.encodeInt(popupKey, now);
    } catch (_) {
    }
  }

  // 仅检查是否需要显示弹窗
  static Future<bool> shouldShowPopup({
    required String popupKey,
    int intervalMinutes = 1440,
  }) async {
    try {
      await _initializeMMKV();

      final lastPopupTime = _mmkv?.decodeInt(popupKey);

      if (lastPopupTime == null || lastPopupTime == 0) {
        return true;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final minutesSinceLastPopup = (now - lastPopupTime) / (1000 * 60);

      bool shouldShow = minutesSinceLastPopup >= intervalMinutes;

      return shouldShow;
    } catch (e) {
      return true;
    }
  }

  // 手动更新弹窗时间
  static Future<void> updateLastPopupTime({
    required String popupKey,
  }) async {
    await _updatePopupTime(popupKey);
  }

  // 重置弹窗时间
  static Future<void> resetPopupTime({
    required String popupKey,
  }) async {
    try {
      await _initializeMMKV();
      _mmkv?.removeValue(popupKey);
    } catch (_) {
    }
  }

  // 获取最后一次显示时间
  static Future<DateTime?> getLastPopupTime({
    required String popupKey,
  }) async {
    try {
      await _initializeMMKV();
      final lastPopupTime = _mmkv?.decodeInt(popupKey);
      return lastPopupTime != null ? DateTime.fromMillisecondsSinceEpoch(lastPopupTime) : null;
    } catch (e) {
      return null;
    }
  }

  //24小时显示
  static Future<bool> shouldShow24HourPopup(String popupKey) {
    return shouldShowAndUpdatePopup(
      popupKey: popupKey,
      intervalMinutes: 1440,
    );
  }

  // 1小时显示
  static Future<bool> shouldShow1HourPopup(String popupKey) {
    return shouldShowAndUpdatePopup(
      popupKey: popupKey,
      intervalMinutes: 60,
    );
  }

  // 1分钟显示
  static Future<bool> shouldShow1MinPopup(String popupKey) {
    return shouldShowAndUpdatePopup(
      popupKey: popupKey,
      intervalMinutes: 1,
    );
  }

  // 获取剩余时间（分钟）
  static Future<int> getRemainingMinutes({
    required String popupKey,
    int intervalMinutes = 1440,
  }) async {
    try {
      await _initializeMMKV();

      final lastPopupTime = _mmkv?.decodeInt(popupKey);
      if (lastPopupTime == null || lastPopupTime == 0) {
        return 0;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final minutesSinceLastPopup = (now - lastPopupTime) / (1000 * 60);
      final remainingMinutes = intervalMinutes - minutesSinceLastPopup;

      return remainingMinutes > 0 ? remainingMinutes.ceil() : 0;
    } catch (e) {
      return 0;
    }
  }


  ///这里是点击才消失的方法
  static Future<bool> shouldShowView({
    required String buttonKey,
    int hideMinutes = 1440,
  }) async {
    try {
      await _initializeMMKV();

      final lastClickTime = _mmkv?.decodeInt(buttonKey);

      // 如果从未点击过，按钮应该显示
      if (lastClickTime == null || lastClickTime == 0) {
        return true;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final minutesSinceClick = (now - lastClickTime) / (1000 * 60);

      // 如果超过隐藏时间，按钮重新显示
      return minutesSinceClick >= hideMinutes;
    } catch (_) {
      return true;
    }
  }

  // 点击的1分钟的方法
  static Future<bool> shouldShowButtonAfter1Min(String buttonKey) {
    return shouldShowView(buttonKey: buttonKey, hideMinutes: 1);
  }

  // 点击的24小时的方法
  static Future<bool> shouldShowButtonAfter24Hour(String buttonKey) {
    return shouldShowView(buttonKey: buttonKey, hideMinutes: 1440);
  }

  //点击的1小时的方法
  static Future<bool> shouldShowButtonAfter1Hour(String buttonKey) {
    return shouldShowView(buttonKey: buttonKey, hideMinutes: 60);
  }
}