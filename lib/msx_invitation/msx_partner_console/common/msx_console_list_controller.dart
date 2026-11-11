import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';

/// 后台列表页 Controller 基类：筛选条件 + 分页列表。
///
/// [T] 为列表项类型，[F] 为筛选条件类型（需不可变，重置时回到 [defaultFilter]）。
/// 子类只需实现 [fetchPage]；加载、刷新、加载更多、筛选、重置和旧请求防覆盖都在这里统一处理。
abstract class MSXConsoleListController<T, F> extends GetxController {
  MSXConsoleListController({
    required this.defaultFilter,
    this.pageSize = 20,
    this.autoLoad = true,
  }) : filter = Rx<F>(defaultFilter);

  final F defaultFilter;
  final int pageSize;

  /// 为 true 时在 onInit 自动加载第一页。
  final bool autoLoad;

  final Rx<F> filter;
  final RxList<T> items = <T>[].obs;
  final Rx<MSXConsoleLoadStatus> status = MSXConsoleLoadStatus.loading.obs;
  final RxBool hasMore = false.obs;
  final RxBool loadingMore = false.obs;

  /// 上一次加载下一页失败；为 true 时列表底部展示重试，触底不再自动请求。
  final RxBool loadMoreFailed = false.obs;

  final MSXConsoleRequestGuard _guard = MSXConsoleRequestGuard();
  int _page = 0;
  String? _nextCursor;

  /// 当前已加载到第几页，从 1 开始。
  int get loadedPage => _page;

  /// 请求 [request] 指定的一页；加载更多时带上一页返回的游标。
  @protected
  Future<MSXConsolePage<T>> fetchPage(F filter, MSXConsolePageRequest request);

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) {
      refreshList();
    }
  }

  @override
  void onClose() {
    _guard.invalidate();
    super.onClose();
  }

  /// 重新加载第一页。已有数据时保留旧列表直到新结果返回（下拉刷新），没有数据时展示加载中。
  Future<void> refreshList() async {
    final id = _guard.next();
    loadingMore.value = false;
    loadMoreFailed.value = false;
    if (items.isEmpty) {
      status.value = MSXConsoleLoadStatus.loading;
    }
    try {
      final result = await fetchPage(
        filter.value,
        MSXConsolePageRequest.first(pageSize),
      );
      if (!_guard.isLatest(id)) {
        return;
      }
      _page = 1;
      _nextCursor = result.nextCursor;
      items.assignAll(result.items);
      hasMore.value = result.hasMore;
      status.value = MSXConsoleLoadStatus.fromCount(items.length);
    } catch (error) {
      if (!_guard.isLatest(id)) {
        return;
      }
      logger.e('partner console list refresh failed: $runtimeType, '
          'errorType=${error.runtimeType}');
      items.clear();
      hasMore.value = false;
      status.value = MSXConsoleLoadStatus.error;
    }
  }

  /// 加载下一页。正在加载、没有更多或列表不在内容状态时忽略；也用于失败后的手动重试。
  ///
  /// 加载期间若触发了刷新或筛选，本次结果作废，避免把旧条件的数据拼到新列表后面。
  Future<void> loadMore() async {
    if (!hasMore.value ||
        loadingMore.value ||
        status.value != MSXConsoleLoadStatus.content) {
      return;
    }
    final id = _guard.current;
    loadingMore.value = true;
    loadMoreFailed.value = false;
    try {
      final result = await fetchPage(
        filter.value,
        MSXConsolePageRequest(
          page: _page + 1,
          pageSize: pageSize,
          cursor: _nextCursor,
        ),
      );
      if (!_guard.isLatest(id)) {
        return;
      }
      _page++;
      _nextCursor = result.nextCursor;
      items.addAll(result.items);
      hasMore.value = result.hasMore;
    } catch (error) {
      if (_guard.isLatest(id)) {
        logger.e('partner console list load more failed: $runtimeType, '
            'page=${_page + 1}, errorType=${error.runtimeType}');
        loadMoreFailed.value = true;
      }
    } finally {
      if (_guard.isLatest(id)) {
        loadingMore.value = false;
      }
    }
  }

  /// 列表滚动到底部附近时自动加载下一页。
  ///
  /// 上次加载失败后不再自动请求，等待用户点击重试，避免停在底部时反复失败重试。
  Future<void> loadMoreOnScroll() async {
    if (loadMoreFailed.value) {
      return;
    }
    await loadMore();
  }

  /// 使用新的筛选条件查询：清空旧列表并展示加载中。
  Future<void> applyFilter(F next) {
    filter.value = next;
    items.clear();
    return refreshList();
  }

  /// 恢复默认筛选条件并重新查询。
  Future<void> resetFilter() => applyFilter(defaultFilter);
}
