import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_module_init_service.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart'; // Added import for MSXHomeCardController

/// 首页卡片服务
class MSXHomeCardService extends GetxService {
  late MSXHomeCardStorageService _storageService;
  
  /// 可见卡片列表
  final RxList<MSXHomeCardModel> visibleCards = <MSXHomeCardModel>[].obs;
  
  /// 是否正在加载
  final RxBool isLoading = false.obs;
  
  @override
  void onInit() {
    super.onInit();
    _initStorageService();
    loadVisibleCards();
  }

  /// 初始化存储服务
  Future<void> _initStorageService() async {
    try {
      // 确保首页模块已初始化
      await MSXHomeModuleInitService.initHomeModule();
      
      // 获取已注册的服务
      _storageService = Get.find<MSXHomeCardStorageService>();
    } catch (e) {
      // 如果获取失败，创建新实例
      _storageService = MSXHomeCardStorageService();
    }
  }

  /// 加载可见的卡片
  Future<void> loadVisibleCards() async {
    isLoading.value = true;
    try {
      final allCards = await _storageService.loadCardConfig();
      
      // 直接使用保存的顺序，不需要额外排序
      visibleCards.value = allCards.where((card) => card.isVisible).toList();
    } catch (e) {
      // 出错时使用默认配置
      final defaultCards = _storageService.getDefaultCards();
      visibleCards.value = defaultCards.where((card) => card.isVisible).toList();
    } finally {
      isLoading.value = false;
    }
  }

  /// 刷新卡片配置
  Future<void> refreshCards() async {
    await loadVisibleCards();
    
    // 通知首页控制器刷新
    try {
      if (Get.isRegistered<MSXHomeCardController>()) {
        final homeCardController = Get.find<MSXHomeCardController>();
        homeCardController.clearCache();
        homeCardController.update();
      }
    } catch (e) {
    }
  }

  /// 获取指定类型的卡片
  MSXHomeCardModel? getCardByType(MSXHomeCardType type) {
    try {
      return visibleCards.firstWhere((card) => card.type == type);
    } catch (e) {
      return null;
    }
  }

  /// 获取指定ID的卡片
  MSXHomeCardModel? getCardById(String id) {
    try {
      return visibleCards.firstWhere((card) => card.id == id);
    } catch (e) {
      return null;
    }
  }

  /// 检查卡片是否可见
  bool isCardVisible(MSXHomeCardType type) {
    final card = getCardByType(type);
    return card?.isVisible ?? false;
  }

  /// 检查卡片是否可见（根据ID）
  bool isCardVisibleById(String id) {
    final card = getCardById(id);
    return card?.isVisible ?? false;
  }
}


