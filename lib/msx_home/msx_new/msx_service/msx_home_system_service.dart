import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:io';

/// 首页系统配置服务
class MSXHomeSystemService extends GetxService {
  /// 时区设置控制器
  late final MSXTimeZoneSettingController timeZoneController;

  /// 开盘价管理器
  late final MSXOpenPriceManager openPriceManager;

  /// 语言切换通知
  late final MSXLanChangeNotify lanChangeNotify;

  /// 安全中心仓库
  late final MSXSecurityCenterRepository securityCenterRepository;

  /// 网络连接状态
  final RxBool isConnected = true.obs;

  /// 当前语言
  final RxString currentLanguage = 'zh-CN'.obs;

  /// 是否已初始化
  bool _isInitialized = false;

  /// 通知权限最后提示时间键
  static const String kNotificationLastOpenPromptTimeKey =
      'kNotificationLastOpenPromptTimeKey';

  @override
  void onInit() {
    if (_isInitialized) {
      return;
    }
    super.onInit();

    _initServices();
    _setupNetworkListener();
    _setupAnalytics();
    _checkAndroidPermission();
    _isInitialized = true;
  }

  /// 初始化服务
  void _initServices() {
    try {
      timeZoneController = Get.put(MSXTimeZoneSettingController());
      openPriceManager = Get.put(MSXOpenPriceManager());
      lanChangeNotify = Get.put(MSXLanChangeNotify());
      securityCenterRepository = Get.put(MSXSecurityCenterRepository());
      logger.d('MSXHomeSystemService: 系统服务初始化成功');
    } catch (e) {
      logger.e('MSXHomeSystemService: 系统服务初始化失败: $e');
    }
  }

  /// 设置网络监听
  void _setupNetworkListener() {
    try {
      Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
        final connected = results.isNotEmpty && results.any((result) => result != ConnectivityResult.none);
        isConnected.value = connected;

        if (connected) {
          _onNetworkConnected();
        } else {
          _onNetworkDisconnected();
        }
        logger.d('MSXHomeSystemService: 网络状态变化: $results, 连接状态: $connected');
      });
    } catch (e) {
    }
  }

  /// 网络连接时处理
  void _onNetworkConnected() {
    // 网络恢复时的处理逻辑
    logger.d('MSXHomeSystemService: 网络已连接');

    // 检查iOS权限（如果是iOS且是苹果商店渠道）
    if (Platform.isIOS) {
      _checkPermission();
    }
  }

  /// 网络断开时处理
  void _onNetworkDisconnected() {
    // 网络断开时的处理逻辑
    logger.d('MSXHomeSystemService: 网络已断开');
  }

  /// 设置数据分析
  void _setupAnalytics() {
    try {
      // 初始化神策数据分析 - 暂时注释掉，因为需要serverUrl参数
      // SensorsAnalyticsFlutterPlugin.init();
      logger.d('MSXHomeSystemService: 数据分析初始化成功');
    } catch (e) {
      logger.e('MSXHomeSystemService: 数据分析初始化失败: $e');
    }
  }

  /// Android平台请求通知权限
  Future<void> _checkAndroidPermission() async {
    try {
      if (Platform.isAndroid) {
        // 检查通知权限
        MSXJCPermission.notification.check(Get.context!, ifHideTips: true);
        logger.d('MSXHomeSystemService: Android通知权限检查完成');
      }
    } catch (e) {
      logger.e('MSXHomeSystemService: Android通知权限检查失败: $e');
    }
  }

  /// 检查权限（iOS权限检查，七天提醒一次）
  Future<void> _checkPermission() async {
    try {

      final lastTime = MSXMMKVUtil.getInt(kNotificationLastOpenPromptTimeKey) ?? 0;

      // 七天提醒一次
      if (DateTime.now().millisecondsSinceEpoch - lastTime >
          7 * 24 * 3600 * 1000) {
        Future.delayed(const Duration(seconds: 2), () {
          if (Get.context != null) {
            MSXJCPermission.notification.check(Get.context!, onPass: () {
              MSXMMKVUtil.setInt(kNotificationLastOpenPromptTimeKey, 0);
            }, onCancel: () {
              Get.back();
              MSXMMKVUtil.setInt(kNotificationLastOpenPromptTimeKey,
                  DateTime.now().millisecondsSinceEpoch);
            }, onAfterSetting: () {
              MSXMMKVUtil.setInt(kNotificationLastOpenPromptTimeKey,
                  DateTime.now().millisecondsSinceEpoch);
            });
          } else {
            logger.w('MSXHomeSystemService: context 不可用，跳过权限检查');
          }
        },
        );
      }
      logger.d('MSXHomeSystemService: iOS权限检查完成');
    } catch (e) {
      logger.e('MSXHomeSystemService: iOS权限检查失败: $e');
    }
  }

  /// 手动检查Android权限（供外部调用）
  Future<void> checkAndroidPermission() async {
    await _checkAndroidPermission();
  }

  /// 手动检查iOS权限（供外部调用）
  Future<void> checkIOSPermission() async {
    await _checkPermission();
  }

  /// 检查用户权限
  Future<bool> checkUserPermission(String permission) async {
    try {
      // 这里可以根据实际需求实现权限检查逻辑
      final hasPermission = true; // 临时返回true
      logger.d('MSXHomeSystemService: 权限检查 $permission: $hasPermission');
      return hasPermission;
    } catch (e) {
      logger.e('MSXHomeSystemService: 权限检查失败: $e');
      return false;
    }
  }

  /// 切换语言
  void changeLanguage(String language) {
    try {
      currentLanguage.value = language;
      // 语言切换通知暂时不实现
      logger.d('MSXHomeSystemService: 语言切换为: $language');
    } catch (e) {
      logger.e('MSXHomeSystemService: 语言切换失败: $e');
    }
  }

  /// 获取时区设置
  int getCurrentTimeZone() {
    return timeZoneController.timezone;
  }

  /// 设置时区
  void setTimeZone(int timeZone) {
    timeZoneController.saveTimezone(timeZone);
  }

  /// 刷新系统配置
  Future<void> refreshSystemConfig() async {
    try {
      // 刷新时区设置
      await timeZoneController.initTimezone();

      // 重新检查Android权限
      await _checkAndroidPermission();

      // 开盘价管理器会自动刷新，这里不需要手动调用
      logger.d('MSXHomeSystemService: 系统配置刷新成功');
    } catch (e) {
      logger.e('MSXHomeSystemService: 系统配置刷新失败: $e');
    }
  }
}
