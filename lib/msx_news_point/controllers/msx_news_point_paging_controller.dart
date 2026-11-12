import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_page_model.dart';

/// 麦点分页列表控制器基类（Section 列表、快讯时间流、搜索结果共用）
///
/// 状态约定：
/// - 首次加载：[isLoading] 为 true，失败进入 [isError] 整页错误态；
/// - 下拉刷新：保留旧数据，失败时只在列表为空时进入整页错误态；
/// - 加载更多：失败只标记 [loadMoreFailed]，尾部提供点击重试；
/// - 刷新与加载更多共用 ticket，刷新会作废进行中的加载更多，旧页数据不会追加到新列表。
abstract class MSXNewsPointPagingController<T> extends GetxController {
  static const int pageSize = 20;

  final RxList<T> items = <T>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isError = false.obs;
  final RxBool hasMore = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool loadMoreFailed = false.obs;

  int _page = 0;
  int _ticket = 0;

  /// 当前已加载的页码（未加载为 0）
  int get page => _page;

  /// 拉取指定页
  Future<MSXNewsPointPageResult<T>> fetchPage(int page, int size);

  /// 日志标签，用于失败诊断
  String get logTag;

  /// 新一页数据替换列表后的回调（子类可清理过期状态）
  @protected
  void onItemsReplaced(List<T> items) {}

  /// 作废进行中的刷新与加载更多，其结果返回后直接丢弃
  @protected
  void invalidatePending() {
    _ticket++;
    isLoadingMore.value = false;
  }

  /// 首次加载或下拉刷新第一页
  Future<void> reload({bool isRefresh = false}) async {
    final currentTicket = ++_ticket;
    if (!isRefresh) isLoading.value = true;
    isError.value = false;
    isLoadingMore.value = false;
    loadMoreFailed.value = false;

    try {
      final result = await fetchPage(1, pageSize);
      if (currentTicket != _ticket) return;
      items.assignAll(result.list);
      onItemsReplaced(result.list);
      hasMore.value = result.hasMore;
      _page = 1;
    } catch (error) {
      if (currentTicket != _ticket) return;
      debugPrint('$logTag reload failed: ${error.runtimeType}');
      isError.value = !isRefresh || items.isEmpty;
    } finally {
      if (currentTicket == _ticket) isLoading.value = false;
    }
  }

  /// 加载下一页；没有更多、正在加载或首屏未完成时忽略
  Future<void> loadMore() async {
    if (!hasMore.value ||
        isLoadingMore.value ||
        isLoading.value ||
        isError.value) {
      return;
    }
    final currentTicket = _ticket;
    final nextPage = _page + 1;
    isLoadingMore.value = true;
    loadMoreFailed.value = false;

    try {
      final result = await fetchPage(nextPage, pageSize);
      if (currentTicket != _ticket) return;
      items.addAll(result.list);
      hasMore.value = result.hasMore;
      _page = nextPage;
    } catch (error) {
      if (currentTicket != _ticket) return;
      debugPrint(
          '$logTag loadMore failed: page=$nextPage, ${error.runtimeType}');
      loadMoreFailed.value = true;
    } finally {
      if (currentTicket == _ticket) isLoadingMore.value = false;
    }
  }
}
