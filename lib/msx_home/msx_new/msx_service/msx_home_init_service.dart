import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';

/// 首页服务初始化
class MSXHomeInitService extends GetxService {
  
  @override
  void onInit() {
    super.onInit();
    _initServices();
  }
  
  /// 初始化所有服务
  void _initServices() {
    // 注册 MSXHomeCardStorageService 为单例
    Get.put<MSXHomeCardStorageService>(MSXHomeCardStorageService(), permanent: true);
  }
  
  /// 手动初始化服务（如果自动初始化失败）
  static void initServices() {
    // 检查服务是否已经注册
    if (!Get.isRegistered<MSXHomeCardStorageService>()) {
      Get.put<MSXHomeCardStorageService>(MSXHomeCardStorageService(), permanent: true);
    }
  }
}
