import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_fear_greed_view.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_market_data_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 市场配置数据服务
class MSXHomeMarketConfigService extends GetxController {
  late MSXHomeRepository _homeRepository;

  /// 市场数据
  final Rx<MSXMarketDataModel?> marketData = Rx<MSXMarketDataModel?>(null);

  /// 是否正在加载
  final RxBool isLoading = false.obs;

  /// 是否已经加载过数据
  final RxBool hasLoadedData = false.obs;

  /// 上次的 upcoming 数据状态
  bool _lastUpcomingWasNull = true;
  
  @override
  void onInit() {
    super.onInit();
    _initRepository();
    loadMarketConfigData();
  }

  /// 初始化仓库
  void _initRepository() {
    try {
      _homeRepository = Get.find<MSXHomeRepository>();
    } catch (e) {
      _homeRepository = MSXHomeRepository();
    }
  }

  /// 加载市场配置数据
  Future<void> loadMarketConfigData({bool forceRefresh = false}) async {
    // 将解析及状态写入也纳入首页数据就绪边界。
    // 覆盖请求返回后的模型应用，再由首页观察器等待绘制帧。
    final performanceTask =
        MSXSentryHomePerformance.instance.beginData('market_config');
    try {
      isLoading.value = true;
      
      final configData = await _homeRepository.getHomeMarketConfig();
      final currentUpcomingIsNull = configData?.upcoming == null;
      final upcomingStateChanged = _lastUpcomingWasNull != currentUpcomingIsNull;
      
      // 更新数据
      marketData.value = configData;
      hasLoadedData.value = true;
      
      // 处理恐惧贪婪指数数据
      if (configData != null) {
        _handleFearGreed(configData);
      }
      
      // 当 upcoming 状态发生变化或强制刷新时更新UI
      if (upcomingStateChanged || forceRefresh) {
        update();
      }
      
      // 更新上次的状态
      _lastUpcomingWasNull = currentUpcomingIsNull;
      
    } catch (e) {
      performanceTask?.finish(outcome: 'error');
      hasLoadedData.value = true;
    } finally {
      performanceTask?.finish();
      isLoading.value = false;
      update(); // 加载状态变化时总是更新UI
    }
  }

  void _handleFearGreed(MSXMarketDataModel configData) {
    MSXHomeFearGreedView.myController?.yesterdayIndex.value =
        configData.fearAndGreedIndex?.yesterdayIndex ?? -1;
    MSXHomeFearGreedView.myController?.currIndex.value =
        configData.fearAndGreedIndex?.currIndex ?? -1;
  }

  /// 刷新数据
  Future<void> refreshMarketConfigData() async {
    await loadMarketConfigData(forceRefresh: true);
  }

  /// 获取即将上线数据
  MSXUpcomingModel? get upcomingData => marketData.value?.upcoming;

  /// 获取 Spotlight 数据
  MSXSpotlightModel? get spotlightData => marketData.value?.spotlight;

  /// 获取恐惧贪婪指数数据
  MSXFearAndGreedIndexModel? get fearAndGreedIndexData => marketData.value?.fearAndGreedIndex;

  /// 检查是否有即将上线数据
  bool get hasUpcomingData => upcomingData != null;

  /// 检查是否有 Spotlight 数据
  bool get hasSpotlightData => spotlightData != null;

  /// 检查是否有恐惧贪婪指数数据
  bool get hasFearAndGreedIndexData => fearAndGreedIndexData != null;

  /// 获取即将上线币种符号
  String? get upcomingSymbol => upcomingData?.symbol;

  /// 获取 Spotlight 币种符号
  String? get spotlightSymbol => spotlightData?.symbol;

  /// 获取即将上线开始时间
  DateTime? get upcomingStartTime => upcomingData?.startDateTime;

  /// 获取 Spotlight 开始时间
  DateTime? get spotlightStartTime => spotlightData?.startDateTime;

  /// 获取 Spotlight 结束时间
  DateTime? get spotlightEndTime => spotlightData?.endDateTime;

  /// 检查 Spotlight 是否已结束
  bool get isSpotlightEnded {
    final endTime = spotlightEndTime;
    if (endTime == null) return false;
    return DateTime.now().isAfter(endTime);
  }

  /// 检查 Spotlight 是否即将开始
  bool get isSpotlightUpcoming {
    final startTime = spotlightStartTime;
    if (startTime == null) return false;
    return DateTime.now().isBefore(startTime);
  }

  /// 检查 Spotlight 是否正在进行中
  bool get isSpotlightActive {
    final startTime = spotlightStartTime;
    final endTime = spotlightEndTime;
    if (startTime == null || endTime == null) return false;
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }

  @override
  void onClose() {
    super.onClose();
  }
}
