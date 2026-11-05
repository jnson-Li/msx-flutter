import 'package:get/get.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_module_init_service.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

  /// 首页卡片编辑控制器
class MSXHomeCardEditController extends GetxController {
  /// 卡片列表（只显示五个核心卡片供编辑）
  final RxList<MSXHomeCardModel> cards = <MSXHomeCardModel>[].obs;

  /// 完整的卡片列表（包含所有卡片，用于保存）
  List<MSXHomeCardModel> _allCards = [];

  /// 是否正在加载
  final RxBool isLoading = false.obs;

  
  /// 是否有更改
  final RxBool hasChanges = false.obs;
  
  /// 原始卡片配置（用于比较是否有更改）
  List<MSXHomeCardModel> _originalCards = [];
  
  /// 存储服务
  late MSXHomeCardStorageService _storageService;

  @override
  void onInit() {
    super.onInit();
    _initStorageService().then((_) {
      loadCards();
    });
  }


  @override
  void onClose() {
    // 在控制器销毁时保存配置
    if (hasChanges.value) {
      logger.d('MSXHomeCardEditController: 控制器销毁时检测到有更改，开始保存...');
      saveOnExit().catchError((e) {
        logger.e('MSXHomeCardEditController: 控制器销毁时保存失败: $e');
      });
    }
    super.onClose();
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

  /// 加载卡片配置
  Future<void> loadCards() async {
    try {
      isLoading.value = true;
      
      // 加载完整的卡片列表
      final allCards = await _storageService.loadCardConfig();
      _allCards = List.from(allCards);
      
      final coreCardIds = ['savings', 'spotlight_coin', 'upcoming', 'fear_greed_index', 'market_coin'];
      
      // 从完整列表中过滤出五个核心卡片
      final coreCards = allCards.where((card) => coreCardIds.contains(card.id)).toList();
      
      // 检查是否有缓存的配置
      final hasCachedConfig = allCards.length > 5; // 如果有超过5个卡片，说明有缓存配置
      
      if (hasCachedConfig && coreCards.length == 5) {
        // 有缓存配置，使用缓存中的顺序
        
        // 按照缓存中的顺序排列核心卡片
        final sortedCoreCards = <MSXHomeCardModel>[];
        for (final card in coreCards) {
          sortedCoreCards.add(card);
        }
        
        cards.assignAll(sortedCoreCards);
      } else {
        // 没有缓存配置，使用默认顺序
        
        // 按 coreCardIds 的默认顺序排列
        final sortedCoreCards = <MSXHomeCardModel>[];
        for (final cardId in coreCardIds) {
          final card = coreCards.firstWhere((card) => card.id == cardId);
          sortedCoreCards.add(card);
        }
        
        cards.assignAll(sortedCoreCards);
      }
      
      _originalCards = List.from(cards);
      

    } catch (e) {

      // 出错时使用默认的核心卡片
      final defaultCards = _storageService.getDefaultCards();
      _allCards = List.from(defaultCards);
      
      final coreCardIds = ['savings', 'spotlight_coin', 'upcoming', 'fear_greed_index', 'market_coin'];
      final coreCards = defaultCards.where((card) => coreCardIds.contains(card.id)).toList();
      
      // 按默认顺序排列
      final sortedCoreCards = <MSXHomeCardModel>[];
      for (final cardId in coreCardIds) {
        final card = coreCards.firstWhere((card) => card.id == cardId);
        sortedCoreCards.add(card);
      }
      
      cards.assignAll(sortedCoreCards);
      _originalCards = List.from(cards);

    } finally {
      isLoading.value = false;
    }
  }

  /// 根据登录态获取显示卡片
  Future<List<MSXHomeCardModel>> getDisplayCards(bool isLoggedIn) async {
    try {
      return await _storageService.getCardsForDisplay(isLoggedIn);
    } catch (e) {
      return _storageService.getDefaultCards();
    }
  }

  /// 移动卡片
  void moveCard(int oldIndex, int newIndex) async {
    
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    
    // 更新显示的核心卡片列表
    cards.insert(
      newIndex,
      cards.removeAt(oldIndex),
    );
    
    // 同步更新完整列表中的核心卡片位置
    _updateAllCardsOrder();

    // 更新更改状态
    _updateHasChanges();
    
    // 等待自动保存完成
    try {
      await _autoSave();
    } catch (e) {
      logger.e('MSXHomeCardEditController: 卡片移动后自动保存失败: $e');
      // 保存失败时，可以在这里添加用户提示
    }
    
    // 通知首页刷新卡片显示
    _notifyHomeRefresh();
  }

  /// 更新完整列表中的核心卡片顺序
  void _updateAllCardsOrder() {
    final coreCardIds = ['spotlight_coin', 'upcoming', 'fear_greed_index', 'market_coin'];
    
    // 从完整列表中移除所有核心卡片
    _allCards.removeWhere((card) => coreCardIds.contains(card.id));
    
    // 找到探索JU卡片的位置
    final exploreMSXIndex = _allCards.indexWhere((card) => card.id == 'explore_ju');

    //不可见卡排序
    visibleSortedCards();
    
    if (exploreMSXIndex != -1) {
      // 在探索JU卡片后插入五个核心卡片（按编辑后的顺序）
      _allCards.insertAll(exploreMSXIndex + 1, cards);
    } else {
      // 如果找不到探索JU卡片，直接添加到末尾
      _allCards.addAll(cards);
    }
    
    logger.d('MSXHomeCardEditController: 已更新完整列表中的核心卡片顺序，完整列表共 ${_allCards.length} 个卡片');
    
    // 打印完整列表中核心卡片的可见性状态
    for (final card in cards) {
      logger.d('核心卡片 ${card.id} 可见性: ${card.isVisible}');
    }
  }

  /// 切换卡片可见性
  void toggleCardVisibility(String cardId) async {
    final index = cards.indexWhere((card) => card.id == cardId);
    if (index != -1) {
      final card = cards[index];
      final updatedCard = card.copyWith(isVisible: !card.isVisible);
      cards[index] = updatedCard;

      _updateAllCardsOrder();
      
      // 更新更改状态
      _updateHasChanges();
      
      // 等待自动保存完成
      try {
        await _autoSave();
        logger.d('MSXHomeCardEditController: 卡片可见性切换后自动保存成功');
      } catch (e) {
        logger.e('MSXHomeCardEditController: 卡片可见性切换后自动保存失败: $e');
        // 保存失败时，可以在这里添加用户提示
      }
      
      // 通知首页刷新卡片显示
      _notifyHomeRefresh();
    }
  }

  /// 保存卡片配置
  Future<void> saveCards() async {
    try {
      await _storageService.saveCardConfig(cards);
      
      // 更新原始配置
      _originalCards = List.from(cards);
      
      // 更新更改状态
      _updateHasChanges();
      
      // 清理 MSXHomeCardController 的缓存，确保显示最新排序
      _clearHomeCardCache();
      
      // 通知首页刷新卡片显示
      _notifyHomeRefresh();
      
    } catch (e) {
      logger.e('MSXHomeCardEditController: 保存卡片失败: $e');
    }
  }

  /// 重置为默认配置
  Future<void> resetToDefault() async {
    try {
      final defaultCards = _storageService.getDefaultCards();
      final coreCardIds = ['savings', 'spotlight_coin', 'upcoming', 'fear_greed_index', 'market_coin'];
      
      // 只重置五个核心卡片
      final coreCards = defaultCards.where((card) => coreCardIds.contains(card.id)).toList();
      cards.assignAll(coreCards);
      
      // 更新更改状态
      _updateHasChanges();
      
      logger.d('MSXHomeCardEditController: 已重置五个核心卡片为默认顺序');
      
    } catch (e) {
      logger.e('MSXHomeCardEditController: 重置失败: $e');
    }
  }

  /// 更新是否有更改
  void _updateHasChanges() {
    if (_originalCards.length != cards.length) {
      hasChanges.value = true;
      return;
    }
    
    // 只比较五个核心卡片的顺序和可见性
    for (int i = 0; i < cards.length; i++) {
      final original = _originalCards[i];
      final current = cards[i];
      
      // 比较ID（顺序）和可见性
      if (original.id != current.id || original.isVisible != current.isVisible) {
        hasChanges.value = true;
        return;
      }
    }
    
    hasChanges.value = false;
  }

  /// 自动保存（静默保存，不显示提示）
  Future<void> _autoSave() async {
    try {
      logger.d('MSXHomeCardEditController: 开始自动保存，核心卡片数量: ${cards.length}，完整列表数量: ${_allCards.length}');
      
      // 打印当前核心卡片顺序
      for (int i = 0; i < cards.length; i++) {
        logger.d('  核心卡片 $i: ${cards[i].id}');
      }
      
      // 保存完整的卡片列表
      final result = await _storageService.saveCardConfig(_allCards);
      logger.d('MSXHomeCardEditController: 自动保存结果: $result');
      
      if (result) {
        // 更新原始配置
        _originalCards = List.from(cards);
        
        // 更新更改状态
        _updateHasChanges();
        
        // 清理 MSXHomeCardController 的缓存
        _clearHomeCardCache();
        
        // 通知首页刷新卡片显示
        _notifyHomeRefresh();
        
        logger.d('MSXHomeCardEditController: 自动保存完成，所有后续操作成功');
      } else {
        logger.e('MSXHomeCardEditController: 自动保存失败：存储服务返回 false');
      }
      
    } catch (e) {
      logger.e('MSXHomeCardEditController: 自动保存失败: $e');
      rethrow; // 重新抛出异常，让调用者知道保存失败
    }
  }

  /// 清理 MSXHomeCardController 的缓存
  void _clearHomeCardCache() {
    try {
      if (Get.isRegistered<MSXHomeCardController>()) {
        final homeCardController = Get.find<MSXHomeCardController>();
        homeCardController.clearCache();
        logger.d('MSXHomeCardEditController: 已清理 MSXHomeCardController 缓存');
      }
    } catch (e) {
      logger.e('MSXHomeCardEditController: 清理 MSXHomeCardController 缓存失败: $e');
    }
  }

  /// 通知首页刷新卡片显示
  void _notifyHomeRefresh() async {
    try {
      if (Get.isRegistered<MSXHomeCardController>()) {
        final homeCardController = Get.find<MSXHomeCardController>();
        // 清理缓存并强制刷新
        homeCardController.clearCache();
        // 重新加载卡片配置
        await homeCardController.loadCards();
        // 触发 UI 更新
        homeCardController.update();
        logger.d('MSXHomeCardEditController: 已通知首页刷新卡片显示');
      }
    } catch (e) {
      logger.e('MSXHomeCardEditController: 通知首页刷新失败: $e');
    }
  }

  /// 返回时保存（如果有更改）
  Future<void> saveOnExit() async {
    if (hasChanges.value) {
      try {
        // 保存完整的卡片列表
        await _storageService.saveCardConfig(_allCards);
        
        // 更新原始配置
        _originalCards = List.from(cards);
        
        // 更新更改状态
        _updateHasChanges();
        
        // 清理 MSXHomeCardController 的缓存，确保显示最新排序
        _clearHomeCardCache();
        
        // 通知首页刷新卡片显示
        _notifyHomeRefresh();
        
        logger.d('MSXHomeCardEditController: 返回时保存成功');
      } catch (e) {
        logger.e('MSXHomeCardEditController: 返回时保存失败: $e');
      }
    }
    // 上报 home_customize 事件
    _trackHomeCustomizeEvent();
  }

  /// 获取排序后的卡片列表（隐藏的卡片自动排列到最下面）
  void visibleSortedCards() {
    // 分离可见和隐藏的卡片
    final visibleCards = <MSXHomeCardModel>[];
    final hiddenCards = <MSXHomeCardModel>[];
    
    for (final card in cards) {
      if (card.isVisible) {
        visibleCards.add(card);
      } else {
        hiddenCards.add(card);
      }
    }
    
    // 可见卡片在前，隐藏卡片在后
    cards.value = [...visibleCards, ...hiddenCards];
  }

  /// 上报首页自定义事件
  void _trackHomeCustomizeEvent() {
    try {
      // 创建卡片ID到埋点obj_id的映射
      final Map<String, String> cardIdToObjId = {
        'savings': MSXHomeElementIds.exploreSavings,
        'spotlight_coin': MSXHomeElementIds.exploreSpotlightCoin,
        'upcoming': MSXHomeElementIds.exploreUpcoming,
        'fear_greed_index': MSXHomeElementIds.exploreFearGreed,
        'market_coin': MSXHomeElementIds.exploreCoinList,
      };
      
      // 获取可见卡片的排序
      final visibleCards = cards.where((card) => card.isVisible).toList();
      
      // 准备埋点参数
      String? rank1, rank2, rank3, rank4, rank5;
      
      // 按顺序映射可见卡片到rank1-5
      for (int i = 0; i < visibleCards.length && i < 5; i++) {
        final card = visibleCards[i];
        final objId = cardIdToObjId[card.id];
        
        if (objId != null) {
          switch (i) {
            case 0:
              rank1 = objId;
              break;
            case 1:
              rank2 = objId;
              break;
            case 2:
              rank3 = objId;
              break;
            case 3:
              rank4 = objId;
              break;
            case 4:
              rank5 = objId;
              break;
          }
        }
      }
      
      // 上报埋点事件
      MSXHomeEventsTracker.trackHomeCustomize(
        rank1: rank1,
        rank2: rank2,
        rank3: rank3,
        rank4: rank4,
        rank5: rank5,
      );
      
      logger.d('MSXHomeCardEditController: 上报 home_customize 事件成功 - rank1: $rank1, rank2: $rank2, rank3: $rank3, rank4: $rank4, rank5: $rank5');
      
    } catch (e) {
      logger.e('MSXHomeCardEditController: 上报 home_customize 事件失败: $e');
    }
  }

  /// 获取根据登录态和设置排序的卡片
}

