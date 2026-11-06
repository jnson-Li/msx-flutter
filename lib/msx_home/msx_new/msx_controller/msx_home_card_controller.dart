import 'dart:async';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_event_service.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_balance_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_hot_coins_view.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_head_widget.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_balance_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_community_controller.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_data_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_notification_card_controller.dart';

/// 整合后的首页卡片控制器
class MSXHomeCardController extends GetxController {
  /// 卡片列表
  final RxList<MSXHomeCardModel> _cards = <MSXHomeCardModel>[].obs;

  /// 可见卡片列表 (可观察变量)
  final RxList<MSXHomeCardModel> _visibleCards = <MSXHomeCardModel>[].obs;

  /// 是否正在编辑
  final RxBool _isEditing = false.obs;

  /// 是否正在加载
  final RxBool _isLoading = false.obs;

  // 从原MSXHomeController迁移的状态
  int unreadNum = 0;
  int imUnreadNum = 0;
  final Rx<MSXHomeModeSelectionType> currentModeType = MSXHomeModeSelectionType.exchange.obs;

  // 刷新控制器
  late final RefreshController refreshController;

  // 货币转换
  String coinConvert = 'usdt';

  // 网络相关
  final repository = MSXHomeRepository();

  // 子控制器
  late MSXNotificationCardController _notificationCardController;
  late MSXMarketDataCardController _marketDataCardController;

  // 事件服务
  late final MSXHomeEventService _eventService;

  // 缓存相关
  List<MSXHomeCardModel>? _cachedVisibleCards;

  /// 上次的登录状态，用于检测状态变化
  bool? _lastLoginStatus;

  /// 获取卡片列表
  List<MSXHomeCardModel> get cards => _cards.toList();

  /// 获取可见卡片列表 (可观察变量)
  RxList<MSXHomeCardModel> get visibleCards => _visibleCards;

  /// 更新可见卡片列表
  /// [forceLoginStatus] 强制使用的登录状态，如果为 null 则使用 MSXUserInfoManager().isLogin()
  void _updateVisibleCards({bool? forceLoginStatus}) {
    try {
      // 如果卡片列表为空，直接返回空列表
      if (_cards.isEmpty) {
        _visibleCards.value = <MSXHomeCardModel>[];
        return;
      }

      // 优先使用传入的登录状态，如果没有则实时检查登录状态
      final isLoggedIn = forceLoginStatus ?? MSXUserInfoManager().isLogin();

      // 如果登录状态发生变化，清理缓存
      if (_cachedVisibleCards != null &&
          _lastLoginStatus != null &&
          _lastLoginStatus != isLoggedIn) {
        _cachedVisibleCards = null;
      }
      _lastLoginStatus = isLoggedIn;

      if (_cachedVisibleCards != null) {
        _visibleCards.value = _cachedVisibleCards!;
        return;
      }


      final visibleCards = _cards.where((card) {
        if (!card.isVisible) {
          return false;
        }
        if (card.type == MSXHomeCardType.news || card.id == 'news') {
          return true;
        }
        if (isLoggedIn) {
          final shouldShow = card.showWhenLoggedIn;
          return shouldShow;
        } else {
          final shouldShow = card.showWhenNotLoggedIn;
          return shouldShow;
        }
      }).toList();

      // 缓存结果
      _cachedVisibleCards = visibleCards;

      _visibleCards.value = visibleCards;
    } catch (e) {
      _visibleCards.value = _cards.where((card) => card.isVisible).toList();
    }
  }

  /// 是否正在编辑
  bool get isEditing => _isEditing.value;

  /// 是否正在加载
  bool get isLoading => _isLoading.value;

  /// 是否已登录
  bool get isLoggedIn => _eventService.isLoggedIn;

  /// 获取登录状态
  RxBool get isLogin => _eventService.loginStatus;

  MSXNotificationCardController get notificationCardController => _notificationCardController;

  MSXMarketDataCardController get marketDataCardController => _marketDataCardController;

  // ========== 统一业务接口 ==========

  // /// 刷新余额数据（供外部调用）
  Future<void> refreshBalanceData() async {
    await MSXHomeBalanceView.myController?.refreshBalance();
  }

  /// 刷新金刚岗位数据
  Future<void> refreshVajraData(BuildContext context) async {
    if (isLoggedIn) {
      try {
        await MSXHomeVajraView.myController?.loadCustomVajra(context);
      } catch (e) {
      }
    }
  }

  /// 刷新市场数据
  Future<void> refreshMarketData() async {
    // 未登录用户不需要刷新市场数据
    if (!isLoggedIn) {
      return;
    }

    try {
      await _marketDataCardController.refreshMarketData();
    } catch (e) {
    }
  }

  /// 刷新Banner数据（登录与未登录均需展示并刷新轮播图）
  Future<void> refreshBannerData() async {
    try {
      await MSXHomeAdBannerView.myController?.refreshNewsData();
    } catch (e) {
    }
  }

  /// 刷新充值引导
  Future<void> refreshDepositGuide() async {
    // 未登录用户不需要刷新banner
    if (!isLoggedIn) {
      return;
    }
    try {
      return MSXHomeHeadWidget.myController?.requestServerTimeAndDepositActive();
    } catch (e) {
    }
  }

  /// 刷新市场数据
  Future<void> refreshHotCoinData() async {
    try {
      await MSXHomeHotCoinsView.myController?.loadHotCoinKlineData(forceRefresh: true);
    } catch (e) {
      logger.e('MSXHomeCardController: banner刷新失败: $e');
    }
  }

  /// 刷新所有卡片数据（下拉刷新和Tab切换时调用）
  Future<void> refreshAllCardsData(BuildContext context) async {
    try {
      final startTime = DateTime.now();
      final isLoggedIn = this.isLoggedIn;

      ///刷新导航栏 chat 和 notification 的数据 静默刷新
      MSXHomeNavigationBar.myController?.refreshImAndNotificationCountData();

      // 优先刷新关键数据，其他数据异步刷新
      final criticalFutures = <Future>[];
      final backgroundFutures = <Future>[];

      // 关键数据：余额和热门币种（用户最关心的数据）
      if (isLoggedIn) {
        criticalFutures.add(refreshBalanceData().timeout(
          const Duration(seconds: 3),
          onTimeout: () => debugPrint('[HOME] 余额超时'),
        ));
        criticalFutures.add(_refreshMarketConfigData().timeout(
          const Duration(seconds: 2),
          onTimeout: () => debugPrint('[HOME] 市场超时'),
        ));
        criticalFutures.add(refreshDepositGuide().timeout(
          const Duration(seconds: 2),
          onTimeout: () => debugPrint('[HOME] 充值超时'),
        ));
      } else {
        criticalFutures.add(refreshHotCoinData().timeout(
          const Duration(seconds: 2),
          onTimeout: () => debugPrint('[HOME]热门超时'),
        ));
      }

      // 背景数据：其他非关键数据
      if (isLoggedIn) {
        backgroundFutures.add(refreshVajraData(context).timeout(
          const Duration(seconds: 3),
          onTimeout: () => debugPrint('[HOME] 金刚岗超时'),
        ));

        backgroundFutures.add(refreshMarketData().timeout(
          const Duration(seconds: 2),
          onTimeout: () => debugPrint('[HOME] 市场超时'),
        ));

        backgroundFutures.add(_refreshCommunityData().timeout(
          const Duration(seconds: 2),
          onTimeout: () => debugPrint('[HOME] 社区超时'),
        ));
      }

      backgroundFutures.add(refreshBannerData().timeout(
        const Duration(seconds: 2),
        onTimeout: () => debugPrint('[HOME]Banner超时'),
      ));

      // 先等待关键数据完成，然后立即更新UI
      try {
        await Future.wait(criticalFutures);
        final criticalEndTime = DateTime.now();
        final criticalDuration = criticalEndTime.difference(startTime);

        // 清理缓存，强制重新计算可见卡片
        _clearCache();
        // 更新可见卡片列表
        _updateVisibleCards();
        // 通知UI更新
        update();
      } catch (e) {
      }

      // 后台异步刷新其他数据
      if (backgroundFutures.isNotEmpty) {
        Future.wait(backgroundFutures).then((_) {
          final endTime = DateTime.now();
          final totalDuration = endTime.difference(startTime);

          // 再次更新UI，确保所有数据都已加载
          _clearCache();
          _updateVisibleCards();
          update();
        }).catchError((e) {
        });
      }
    } catch (e) {
    }
  }

  /// 刷新社区卡片数据
  Future<void> _refreshCommunityData() async {
    try {
      if (Get.isRegistered<MSXHomeCommunityController>()) {
        await Get.find<MSXHomeCommunityController>().refreshAll();
      }
    } catch (e) {
    }
  }

  /// 刷新市场配置数据
  Future<void> _refreshMarketConfigData() async {
    try {
      if (Get.isRegistered<MSXHomeMarketConfigService>()) {
        final marketConfigService = Get.find<MSXHomeMarketConfigService>();
        await marketConfigService.refreshMarketConfigData();
      }
    } catch (e) {
    }
  }

  /// 开始市场数据监听
  void startMarketDataFollow() {
    // 未登录用户不需要市场数据监听
    if (!isLoggedIn) {
      return;
    }

    try {
      _marketDataCardController.startMarketDataFollow();
    } catch (e) {
    }
  }

  /// 停止市场数据监听
  void stopMarketDataFollow() {
    // 未登录用户不需要停止市场数据监听
    if (!isLoggedIn) {
      return;
    }

    try {
      _marketDataCardController.stopMarketDataFollow();
    } catch (e) {
    }
  }

  /// 处理IM未读消息数量
  void handleImUnreadNum(int unreadNum) {
    this.imUnreadNum = unreadNum;
    MSXHomeNavigationBar.myController?.haveImUnread.value = imUnreadNum;
  }

  /// 处理通知未读数量
  void handleNotificationUnreadNum(int unreadNum) {
    this.unreadNum = unreadNum;
    MSXHomeNavigationBar.myController?.haveUnReadNotify.value = unreadNum;
  }

  // ========== 私有方法 ==========
  @override
  void onInit() {
    super.onInit();
    _initServices();
    _initSubControllers();
    _setupRefreshController();
    _initOtherServices();
    // 初始化可见卡片列表
    _updateVisibleCards();
    // 延迟加载卡片，确保服务完全初始化
    Future.microtask(() => loadCards());
  }

  /// 初始化服务
  void _initServices() {
    try {
      // 确保 MSXHomeEventService 被正确初始化
      if (Get.isRegistered<MSXHomeEventService>()) {
        _eventService = Get.find<MSXHomeEventService>();
      } else {
        _eventService = Get.put(MSXHomeEventService(), permanent: true);
      }
    } catch (e) {
    }
  }

  /// 初始化子控制器
  void _initSubControllers() {
    try {
      _notificationCardController = Get.put(MSXNotificationCardController());
      _marketDataCardController = Get.put(MSXMarketDataCardController());
    } catch (e) {
    }
  }

  /// 设置刷新控制器
  void _setupRefreshController() {
    refreshController = RefreshController(initialRefresh: false);
  }

  /// 设置通知
  void _setupNotifications() {
    // 检查IM未读消息
  }

  ///其他不是首页的预启动服务
  void _initOtherServices() {
    if (isLoggedIn) {
      try {
        MSXPayService.start(delCache: true);
      } catch (e) {}
    }
  }

  /// 登录状态变化处理（由HomeEventService调用）
  void onLoginStatusChanged(bool isLoggedIn) {
    try {

      if (isLoggedIn) {
        // 用户登录：刷新余额数据，加载用户相关数据
        _updateBalanceCardData();

        // 可以在这里添加其他登录后的初始化逻辑
        _loadUserSpecificData();
        unawaited(_refreshCommunityData());

        // 启动JuPay相关服务支持首页扫码
        MSXPayService.start(delCache: true);
      } else {
        // 用户登出：清理用户相关数据
        _clearUserData();
        // 关闭JuPay 服务
        MSXPayService.close();
      }

      // 强制清除缓存，确保使用最新的登录状态
      _clearCache();
      // 更新上次登录状态，确保 _updateVisibleCards 能正确检测到状态变化
      _lastLoginStatus = isLoggedIn;
      // 更新可见卡片列表，传入明确的登录状态，避免时序问题
      _updateVisibleCards(forceLoginStatus: isLoggedIn);
      // 刷新卡片列表
      _cards.refresh();
      // 通知 GetX 更新 UI
      update();

    } catch (e) {
    }
  }

  /// 加载用户特定数据
  void _loadUserSpecificData() {
    try {
      // 加载用户市场数据
      _marketDataCardController.refreshMarketData();

    } catch (e) {
    }
  }

  /// 清理用户数据
  void _clearUserData() {
    try {
      // 清理余额数据

      // 清理通知数据
      _notificationCardController.clearNotifications();

      if (Get.isRegistered<MSXHomeCommunityController>()) {
        Get.find<MSXHomeCommunityController>().clearAnnouncements();
      }

      // 清理缓存
      _clearCache();

    } catch (e) {
    }
  }

  /// 清理缓存
  void _clearCache() {
    _cachedVisibleCards = null;
  }

  /// 去除重复卡片（根据ID去重）
  List<MSXHomeCardModel> _removeDuplicateCards(List<MSXHomeCardModel> cards) {
    final Map<String, MSXHomeCardModel> uniqueCardsMap = {};

    for (final card in cards) {
      if (!uniqueCardsMap.containsKey(card.id)) {
        uniqueCardsMap[card.id] = card;
      } else {
      }
    }

    final uniqueCards = uniqueCardsMap.values.toList();
    if (uniqueCards.length != cards.length) {
    }

    return uniqueCards;
  }

  /// 公共方法：清理缓存（供外部调用）
  void clearCache() {
    _clearCache();
  }

  /// 强制刷新可见卡片（供外部调用）
  void refreshVisibleCards() {
    _clearCache();
    _updateVisibleCards();
    update();
  }

  /// 加载卡片配置
  Future<void> loadCards() async {
    // 防止重复加载
    if (_isLoading.value) {
      return;
    }

    _isLoading.value = true;

    // 声明存储服务变量
    MSXHomeCardStorageService? storageService;

    try {
      // 使用 MSXHomeCardStorageService 来加载卡片配置，确保数据一致性
      try {
        storageService = Get.find<MSXHomeCardStorageService>();
      } catch (e) {
        storageService = MSXHomeCardStorageService();
      }

      final cards = await storageService.loadCardConfig();

      // 去重处理：确保没有重复的卡片ID
      final uniqueCards = _removeDuplicateCards(cards);
      _cards.value = uniqueCards;


      // 更新余额卡片数据
      _updateBalanceCardData();

      // 清理缓存，强制重新计算可见卡片
      _clearCache();
      // 更新可见卡片列表
      _updateVisibleCards();
    } catch (e) {
      // 出错时使用默认配置
      try {
        if (storageService != null) {
          final defaultCards = storageService.getDefaultCards();
          _cards.value = defaultCards;
        } else {
          // 如果 storageService 为空，创建一个新的实例
          final newStorageService = MSXHomeCardStorageService();
          final defaultCards = newStorageService.getDefaultCards();
          _cards.value = defaultCards;
        }
      } catch (defaultError) {
        // 如果连默认配置都获取失败，创建一个空的卡片列表
        _cards.value = <MSXHomeCardModel>[];
      }
      _clearCache();
      // 更新可见卡片列表
      _updateVisibleCards();
    } finally {
      _isLoading.value = false;
    }
  }

  /// 更新余额卡片数据
  void _updateBalanceCardData() {
    // 暂时注释掉，因为 MSXHomeCardModel 已经移除了 data 字段
    // 如果需要更新余额数据，可以在这里实现
  }

  /// 保存卡片配置
  Future<void> _saveCards() async {
    try {
      // 保存前先去重
      final uniqueCards = _removeDuplicateCards(_cards);
      if (uniqueCards.length != _cards.length) {
        _cards.value = uniqueCards;
      }

      final storageService = Get.find<MSXHomeCardStorageService>();
      await storageService.saveCardConfig(_cards);
    } catch (e) {
    }
  }

  /// 更新卡片可见性
  void updateCardVisibility(String cardId, bool isVisible) {
    final index = _cards.indexWhere((card) => card.id == cardId);
    if (index != -1) {
      final card = _cards[index];
      _cards[index] = card.copyWith(isVisible: isVisible);
      _clearCache();
      _saveCards();
    }
  }

  /// 更新卡片数据
  void updateCardData(String cardId, Map<String, dynamic> data) {
    final index = _cards.indexWhere((card) => card.id == cardId);
    if (index != -1) {
      final card = _cards[index];
      _cards[index] = card.copyWith(data: data);
      _saveCards();
    }
  }

  /// 添加卡片
  void addCard(MSXHomeCardModel card) {
    // 检查是否已存在相同ID的卡片
    final existingIndex = _cards.indexWhere((existingCard) => existingCard.id == card.id);
    if (existingIndex != -1) {
      _cards[existingIndex] = card;
    } else {
      _cards.add(card);
    }
    _clearCache(); // 清理缓存
    _saveCards();
  }

  /// 删除卡片
  void removeCard(String cardId) {
    _cards.removeWhere((card) => card.id == cardId);
    _saveCards();
  }

  /// 重置为默认配置
  Future<void> resetToDefault() async {
    try {
      MSXHomeCardStorageService storageService;
      try {
        storageService = Get.find<MSXHomeCardStorageService>();
      } catch (e) {
        storageService = MSXHomeCardStorageService();
      }

      _cards.value = storageService.getDefaultCards();
      await _saveCards();
    } catch (e) {
    }
  }

  /// 根据登录状态获取可见卡片
  List<MSXHomeCardModel> getVisibleCardsForLoginStatus(bool isLoggedIn) {
    return _cards.where((card) {
      if (!card.isVisible) return false;
      if (card.type == MSXHomeCardType.news || card.id == 'news') {
        return true;
      }
      if (isLoggedIn) {
        return card.showWhenLoggedIn;
      } else {
        return card.showWhenNotLoggedIn;
      }
    }).toList();
  }

  /// 处理导航模式变化
  void handleNavigationChangedMode(BuildContext context, MSXHomeModeSelectionType type) {
    if (currentModeType.value == type) return;
    switch (type) {
      case MSXHomeModeSelectionType.exchange:
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: true));
        context.go(MSXRouterManifest.mainPage);
        break;
      case MSXHomeModeSelectionType.web3wallet:
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: false));
        context.go(MSXWeb3WalletsRouters.web3WalletContainer);
        currentModeType.value = MSXHomeModeSelectionType.exchange;
        break;
      case MSXHomeModeSelectionType.pay:
        if (MSXUserInfoManager().isLogin() == false) {
          pushToLogin();
          return;
        }
        eventBus.fire(MSXWeb3SwitchEvent(fromWeb3: false, goJuPay: true));
        context.go(MSXRouterManifest.msxPayHome);
        currentModeType.value = MSXHomeModeSelectionType.exchange;
        break;
    }
  }

  /// 处理搜索热门币种
  Future<void> handleSearchHotCoins() async {
    try {
      // 实现搜索热门币种的逻辑
    } catch (e) {
    }
  }

  ///处理计价货币改变
  void handleWatchCoinConvert(String value) {
    try {
      final controller = Get.find<MSXHomeBalanceCardController>();
      if (value != controller.coinConvert) {
        controller.coinConvert = value;
        controller.refreshBalance();
      }
    } catch (e) {}
  }

  @override
  void onClose() {
    try {
      // 停止市场数据监听
      stopMarketDataFollow();

      // 清理子控制器
      _cleanupSubControllers();

      // 清理刷新控制器
      refreshController.dispose();

    } catch (e) {
    } finally {
      super.onClose();
    }
  }

  /// 清理子控制器
  void _cleanupSubControllers() {
    try {
    } catch (e) {
    }
  }
}
