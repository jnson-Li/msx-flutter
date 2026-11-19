import 'package:msx/msx_home/msx_new/msx_controller/msx_vajra_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_community_controller.dart';
import 'package:get/get.dart';
import 'msx_home_security_preload_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_community_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_financial_product_data_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_countdown_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_ad_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_version_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_system_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_event_service.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_detail_service.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

/// 首页模块初始化服务
class MSXHomeModuleInitService extends GetxService {
  static bool _isInitialized = false;
  static bool _isCoreInitialized = false;

  /// 初始化首页模块（完整初始化）
  static Future<void> initHomeModule() async {
    if (_isInitialized) {
      return;
    }

    try {
      // 首先初始化核心服务
      await _initCoreServices();

      // 然后初始化其他服务
      await _initOtherServices();

      _isInitialized = true;
    } catch (e) {
    }
  }

  /// 初始化核心服务（应用启动时调用）
  static Future<void> initCoreServices() async {
    if (_isCoreInitialized) {
      return;
    }

    try {
      await _initCoreServices();
      _isCoreInitialized = true;
    } catch (e) {
    }
  }

  /// 初始化核心服务
  static Future<void> _initCoreServices() async {
    // 首先初始化首页仓库，因为其他服务都依赖它
    if (!Get.isRegistered<MSXHomeRepository>()) {
      Get.put<MSXHomeRepository>(MSXHomeRepository(), permanent: true);
    }

    // 首页常驻持有安全等级，进入个人中心可直接复用同账号快照和在途请求。
    if (!Get.isRegistered<MSXHomeSecurityPreloadService>()) {
      Get.put<MSXHomeSecurityPreloadService>(
          MSXHomeSecurityPreloadService(), permanent: true);
    }

    // 初始化首页卡片存储服务
    if (!Get.isRegistered<MSXHomeCardStorageService>()) {
      Get.put<MSXHomeCardStorageService>(MSXHomeCardStorageService(),
          permanent: true);
    }

    // 初始化首页广告服务
    if (!Get.isRegistered<MSXHomeAdService>()) {
      Get.put<MSXHomeAdService>(MSXHomeAdService(), permanent: true);
    }

    // 初始化首页版本检测服务
    if (!Get.isRegistered<MSXHomeVersionService>()) {
      Get.put<MSXHomeVersionService>(MSXHomeVersionService(), permanent: true);
    }

    // 初始化首页系统配置服务
    if (!Get.isRegistered<MSXHomeSystemService>()) {
      final systemService = Get.put<MSXHomeSystemService>(MSXHomeSystemService(), permanent: true);
      //特殊处理保证立即执行
      systemService.onInit();
    }

    // 初始化首页事件监听服务
    if (!Get.isRegistered<MSXHomeEventService>()) {
      Get.put<MSXHomeEventService>(MSXHomeEventService(), permanent: true);
    }
  }

  /// 初始化其他服务
  static Future<void> _initOtherServices() async {

    // 初始化首页市场配置服务
    if (!Get.isRegistered<MSXHomeMarketConfigService>()) {
      Get.put<MSXHomeMarketConfigService>(MSXHomeMarketConfigService(),
          permanent: true);
    }
    if (!Get.isRegistered<MSXHomeMarketDetailService>()) {
      Get.put<MSXHomeMarketDetailService>(MSXHomeMarketDetailService(), permanent: true);
    }

    // 初始化金融产品数据服务（用于交易 tab 和资产 tab）
    if (!Get.isRegistered<MSXFinancialProductDataService>()) {
      Get.put<MSXFinancialProductDataService>(MSXFinancialProductDataService(), permanent: true);
    }

    // 初始化首页社区服务
    if (!Get.isRegistered<MSXHomeCommunityService>()) {
      Get.put<MSXHomeCommunityService>(MSXHomeCommunityService(), permanent: true);
    }
    
    // 初始化首页社区控制器
    if (!Get.isRegistered<MSXHomeCommunityController>()) {
      Get.put<MSXHomeCommunityController>(
        MSXHomeCommunityController(
          discoverMaxToShow: 10,
          announcementMaxToShow: 20,
        ),
        permanent: true,
      );
    }

    // 初始化倒计时服务
    if (!Get.isRegistered<MSXCountdownService>()) {
      Get.put<MSXCountdownService>(MSXCountdownService(), permanent: true);
    }

    // 初始化首页导航控制器
    if (!Get.isRegistered<MSXHomeNavigationController>()) {
      Get.put<MSXHomeNavigationController>(MSXHomeNavigationController(),
          permanent: true);
    }

    // 初始化合约角标服务（现货合约导流气泡）
    if (!Get.isRegistered<MSXFutureCouponBadgeService>()) {
      Get.put<MSXFutureCouponBadgeService>(MSXFutureCouponBadgeService(), permanent: true);
      // 进入首页就请求卡券数据
      MSXFutureCouponBadgeService.instance.fetchBadgeData();
    }

  }

  /// 检查是否已初始化
  static bool get isInitialized => _isInitialized;

  /// 检查核心服务是否已初始化
  static bool get isCoreInitialized => _isCoreInitialized;

  /// 重置初始化状态
  static void reset() {
    _isInitialized = false;
    _isCoreInitialized = false;
  }

  /// 检查特定服务是否已注册
  static bool isServiceRegistered<T>() {
    return Get.isRegistered<T>();
  }

  /// 获取已注册的服务
  static T? getService<T>() {
    if (Get.isRegistered<T>()) {
      return Get.find<T>();
    }
    return null;
  }

  /// 确保用户相关服务已初始化（用户登录后调用）
  static Future<void> ensureUserServices() async {
    try {
      // 初始化 MSXHomeMarketConfigService（负责 Spotlight、Upcoming、恐惧贪婪指数等）
      if (!Get.isRegistered<MSXHomeMarketConfigService>()) {
        Get.put<MSXHomeMarketConfigService>(MSXHomeMarketConfigService(), permanent: true);
      }
      // 初始化 MSXHomeMarketDetailService
      if (!Get.isRegistered<MSXHomeMarketDetailService>()) {
        Get.put<MSXHomeMarketDetailService>(MSXHomeMarketDetailService(), permanent: true);
      }
      if (!Get.isRegistered<MSXVajraCardController>()) {
        Get.put(MSXVajraCardController(), permanent: true);
      }
    } catch (e) {
    }
  }

  /// 清理用户相关服务（用户登出后调用）
  static void cleanupUserServices() {
    try {
      if (!MSXUserInfoManager().isLogin()) {
        // 清理 MSXHomeMarketDetailService
        if (Get.isRegistered<MSXHomeMarketDetailService>()) {
          Get.delete<MSXHomeMarketDetailService>();
        }
        
        // 清理 MSXVajraCardController
        if (Get.isRegistered<MSXVajraCardController>()) {
          Get.delete<MSXVajraCardController>();
        }
        
      }
    } catch (e) {
    }
  }
}
