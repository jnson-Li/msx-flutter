import 'dart:io';

import 'package:msx/msx_common/msx_a_b_switch_manager.dart';
import 'package:mmkv/mmkv.dart';
import 'package:rate_my_app/rate_my_app.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// appstore 应用评分管理类
class MSXRateAppStoreManager {
  static final MSXRateAppStoreManager _instance = MSXRateAppStoreManager._internal();

  factory MSXRateAppStoreManager() => _instance;

  MSXRateAppStoreManager._internal();

  late RateMyApp _rateMyApp;
  final String googlePlayIdentifier = 'com.app.ex';
  final String appStoreIdentifier = '6748295209';
  final String _tag = 'MSXRateAppStoreManager';

  // MMKV key for storing last shown timestamp
  static const String _lastShownKey = 'rate_app_last_shown_timestamp';
  static const int _throttleDaysProduction = 7; // 正式包
  static bool isInit = false;

  // 检查是否在7天内已经显示过 ，
  bool _isWithinThrottlePeriod() {
    const int throttlePeriod = _throttleDaysProduction;
    final mmkv = MMKV.defaultMMKV();
    final lastShownTimestamp = mmkv.decodeInt(_lastShownKey, defaultValue: 0);

    if (lastShownTimestamp == 0) {
      return false;
    }

    final lastShownDate = DateTime.fromMillisecondsSinceEpoch(lastShownTimestamp);
    final now = DateTime.now();
    final difference = now.difference(lastShownDate).inDays;

    return difference < throttlePeriod;
  }

  // 初始化 RateMyApp
  Future<void> init(BuildContext context) async {
    if (!Platform.isAndroid) return;


    _rateMyApp = RateMyApp(
      minDays: 0, // 最小天数后显示
      remindDays: 7, // 提醒间隔
      googlePlayIdentifier: googlePlayIdentifier,
      appStoreIdentifier: appStoreIdentifier,
    );

    await _rateMyApp.init();
    isInit = true;

    _rateMyApp.conditions.forEach((condition) {
      if (condition is DebuggableCondition) {
        condition.printToConsole();
      }
    },
    );
  }

  // 显示评分对话框
  Future<void> showRateDialog(BuildContext context) async {
    if (!Platform.isAndroid) return;

    MSXABSwitchModel? abSwitchModel = await MSXABSwitchManager().getABSwitch();
    if (abSwitchModel?.rateGoogleAppStore != true) {
      return;
    }

    // 检查是否在7天内已经显示过
    if (_isWithinThrottlePeriod()) {
      return;
    }
    try {
      if (!isInit) {
        await init(context);
      }
      final isNativeReviewDialogSupported = await _rateMyApp.isNativeReviewDialogSupported;
      if (isNativeReviewDialogSupported == true) {
        await _rateMyApp.launchNativeReviewDialog();
        return;
      }
      // 记录本次显示时间
      final mmkv = MMKV.defaultMMKV();
      mmkv.encodeInt(_lastShownKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
    }
  }

  // 可选：重置偏好（用于测试）
  Future<void> reset() async {
    await _rateMyApp.reset();
  }
}
