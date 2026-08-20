import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';

/// 处理UI操作逻辑，精细话控制刷新时机
/// 横向 & 纵向滑动是不刷新页面，但是数据会更新，停止滑动后发起页面刷新
extension MSXUIRefresh on MSXFutureQuotaListController {
  /// 滚动与可见性便捷状态
  bool get isHorizontalScrolling =>
      pageController?.isUserHorizontalScrolling.value == true;
  bool get isVerticalScrolling => isUserVerticalScrolling.value == true;
  bool get isScrolling => isHorizontalScrolling || isVerticalScrolling;
  bool get isActive => isActivePage.value == true;

  /// 统一触发全量列表UI刷新的方法，附带诊断日志
  void triggerQuotaListUpdate({String reason = ''}) {
    final bool isHorizontalScrolling =
        pageController?.isUserHorizontalScrolling.value == true;
    final bool isVertScrolling = isUserVerticalScrolling.value == true;
    // 不可见或滚动中一律积压，停止后统一补发
    if (!isActive || isHorizontalScrolling || isVertScrolling) {
      if (!isActive) {
        futureLog('[FutureQuotaList] UI 全量刷新跳过 [${tabBean.name ?? tabBean.id}] 非当前页面',
            tag: 'FutureUI');
      } else {
        futureLog('[FutureQuotaList] UI 全量刷新跳过 [${tabBean.name ?? tabBean.id}] 滚动中',
            tag: 'FutureUI');
      }
      return;
    } else {
      futureLog(
          '[FutureQuotaList] UI 全量刷新触发 [${tabBean.name ?? tabBean.id}]'
              ' 原因: $reason'
              ' | 横向滚动: $isHorizontalScrolling'
              ' | 纵向滚动: $isVertScrolling'
              ' | 当前页面: $isActive'
              ' | 加载中: ${isLoading.value}'
              ' | 刷新中: ${isRefreshing.value}'
              ' | 列表长度: ${listData.length}',
          tag: 'FutureUI');
    }
    update([MSXFutureQuotaListController.quotaListUpdate]);
  }

  /// 设置页面Controller监听
  void setupPageControllerListener() {
    try {
      // 优先按页面传入的 tag 绑定对应的页面控制器
      if (pageControllerTag != null &&
          Get.isRegistered<MSXFutureQuotaPageController>(tag: pageControllerTag)) {
        pageController =
            Get.find<MSXFutureQuotaPageController>(tag: pageControllerTag);
      } else {
        pageController = null;
        futureError('[FutureQuotaList] 111 [${tabBean.name ?? tabBean.id}] 无法找到页面Controller');
        return;
      }
      futureLog('[FutureQuotaList] [${tabBean.name ?? tabBean.id}] 成功找到页面Controller');

      // 初始化当前页状态
      try {
        final bool initialActive =
            (pageController?.currentTabIndex.value ?? -1) == index;
        isActivePage.value = initialActive;
        futureLog(
            '[FutureQuotaList] [${tabBean.name ?? tabBean.id}] 初始是否当前页面: $initialActive (index: $index, current: ${pageController?.currentTabIndex.value})');
      } catch (_) {}

      // 监听页面切换，非当前页不刷新列表
      activePageWorker = ever<int>(
        pageController!.currentTabIndex,
            (int currentIdx) {
          final bool nowActive = currentIdx == index;
          final bool beforeActive = isActivePage.value;
          isActivePage.value = nowActive;
          futureLog(
              '[FutureQuotaList] 页面激活状态 [${tabBean.name ?? tabBean.id}] 当前索引:$currentIdx, 我的索引:$index, 是否当前页:$nowActive');
          if (!nowActive) {
            // 离开当前页，停止WS监听节省资源
            stopWatchingSymbols(eventName: 'becameInactive');
          } else if (!beforeActive && nowActive) {
            // 回到当前页：不强制建立监听，由滚动停止或后续显式动作触发 reseed
            Future.microtask(() {
              startWatchingSymbols(eventName: 'becameActive');
            });
            Future.delayed(const Duration(milliseconds: 150), () {
              reseedFromCurrentTickers(reason: 'becameActive');
              triggerQuotaListUpdate(reason: '切为当前页，补发UI刷新');
            });
          }
        },
      );
      // 监听横向滑动状态，当结束且存在积压更新时，触发一次全量更新
      userHorizontalScrollingWorker = ever<bool>(
        pageController!.isUserHorizontalScrolling,
            (bool isScrolling) => _onScrollStateChanged(
          isScrolling: isScrolling,
          axis: 'horizontal',
        ),
      );
      // 监听纵向滚动状态，当结束且存在积压更新时，触发一次全量更新
      userVerticalScrollingWorker = ever<bool>(
        isUserVerticalScrolling,
            (bool isScrolling) => _onScrollStateChanged(
          isScrolling: isScrolling,
          axis: 'vertical',
        ),
      );

      convertCoinUnitWorker = ever<String>(
        pageController!.convertCoinUnit,
            (String currency) {
          futureApiLog('[FutureQuotaList] 法币单位改变 list 刷新数据');
          refreshData(forceRefresh: false);
        },
      );


      subplatesWorker = ever<List<MSXQuotaItemModel>>(
        pageController!.tabs,
            (List<MSXQuotaItemModel> subplates) {
          for (var element in subplates) {
            if (element.id == tabBean.id) {
              tabBean.subplates = element.subplates;
              initSubplates();
            }
          }
        },
      );
    } catch (e) {
      futureError('[FutureQuotaList] 222 [${tabBean.name ?? tabBean.id}] 无法找到页面Controller', error: e);
    }
  }

  /// 统一处理滚动状态变化（横向/纵向复用）：
  /// 仅在滚动结束且为当前页时触发一次全量更新，不引入数据缓冲逻辑
  void _onScrollStateChanged(
      {required bool isScrolling, required String axis}) {
    String axisName = axis == 'horizontal' ? '横向' : '纵向';
    futureLog(
        '[FutureQuotaList] 滚动监听 [${tabBean.name ?? tabBean.id}] axis: $axisName, isScrolling: $isScrolling, isActive: ${isActive}',
        tag: 'FutureUI');

    if (isScrolling) {
      // 开始滚动：若为当前页可按需确保监听已建立
      if (isActive && tickersWorker == null) {
        startWatchingSymbols(eventName: '$axisName ScrollStart');
      }
      return;
    }

    // 滚动结束：仅当两个方向都不在滚动且为当前页时，直接进行一次全量同步（不使用缓冲）
    Future.delayed(const Duration(milliseconds: 150), () {
      final bool notH =
          pageController?.isUserHorizontalScrolling.value != true;
      final bool notV = isUserVerticalScrolling.value != true;
      if (notH && notV && isActive) {
        reseedFromCurrentTickers(reason: '${axis}ScrollEnd');
      }
    });
  }
}