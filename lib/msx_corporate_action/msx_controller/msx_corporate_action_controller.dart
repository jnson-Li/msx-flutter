import 'package:get/get.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_corporate_action/msx_widget/msx_corporate_action_filter_sheet.dart';

/// 单个 Tab 的列表加载状态。
enum MSXCorporateActionLoadKind {
  /// 首次加载或重新加载中（列表为空时展示加载态）
  loading,

  /// 已有数据（可能为空列表，空列表由页面展示空状态）
  success,

  /// 加载失败且当前没有可展示数据
  failed,
}

/// 单个 Tab（进行中 / 已结束）的独立列表状态与分页游标。
class MSXCorporateActionTabState {
  final items = <MSXCorporateActionItem>[].obs;
  final loadKind = MSXCorporateActionLoadKind.loading.obs;
  final hasMore = false.obs;

  /// 已成功加载的最后一页，0 表示未加载
  int page = 0;

  /// 请求序号：刷新或翻页都会递增，旧请求返回时序号不一致即丢弃。
  int requestId = 0;

  /// 是否已经发起过首次加载，用于懒加载
  bool started = false;

  /// 加载更多正在进行，避免重复触发翻页
  bool loadingMore = false;

  /// 重新加载（含下拉刷新）正在进行。下拉刷新不清空列表，[page]、[hasMore] 仍是旧值，
  /// 只靠这两个字段拦不住翻页：刷新期间再翻页，会和刷新抢同一份列表。
  bool reloading = false;
}

/// 本次刷新或翻页的结果，供页面更新下拉刷新控件。
class MSXCorporateActionLoadResult {
  const MSXCorporateActionLoadResult({
    required this.applied,
    required this.success,
    required this.hasMore,
  });

  /// 已被更新的请求替换时为 false，调用方不要改刷新控件状态。
  final bool applied;
  final bool success;
  final bool hasMore;

  /// 请求已过期，结果被丢弃
  static const stale = MSXCorporateActionLoadResult(
      applied: false, success: false, hasMore: false);

  /// 是否为过期请求的结果。和「护栏直接返回」（同样 `applied=false`）要区分开：
  /// 前者说明有更新的请求在接管，调用方不能动界面状态；后者是没有发起请求。
  bool get isStale => identical(this, MSXCorporateActionLoadResult.stale);
}

/// 公司行动列表状态。页面级 Controller，随页面创建、页面销毁时释放，不注册到全局依赖。
///
/// 两个 Tab 各自分页，首次进入某个 Tab 时才加载。
/// 筛选条件对两个 Tab 共用，变化后重置两个 Tab，当前可见的 Tab 立即重新加载。
class MSXCorporateActionController extends GetxController {
  MSXCorporateActionController({MSXCorporateActionRepository? repository})
      : _repository = repository ?? MSXCorporateActionRepository();

  final MSXCorporateActionRepository _repository;

  /// 每页条数，接口上限 50
  static const pageSize = 20;

  final ongoing = MSXCorporateActionTabState();
  final finished = MSXCorporateActionTabState();

  /// 当前筛选条件，两个 Tab 共用
  MSXCorporateActionFilter _filter = const MSXCorporateActionFilter();
  MSXCorporateActionFilter get filter => _filter;

  MSXCorporateActionTabState stateOf(MSXCorporateActionTab tab) =>
      tab == MSXCorporateActionTab.ongoing ? ongoing : finished;

  /// 首次进入某个 Tab 时调用：已经加载过则跳过。
  Future<void> ensureLoaded(MSXCorporateActionTab tab) async {
    if (stateOf(tab).started) return;
    await reload(tab);
  }

  /// 重新加载第一页。[showLoading] 为 true 时清空列表并展示加载态（首次、重试）；
  /// 下拉刷新传 false，保留旧列表直到新数据返回。
  Future<MSXCorporateActionLoadResult> reload(
    MSXCorporateActionTab tab, {
    bool showLoading = true,
  }) async {
    final state = stateOf(tab);
    state.started = true;
    final id = ++state.requestId;
    state.loadingMore = false;
    // 标记重载进行中，期间 [loadMore] 会被拒绝；成功、失败都会在下面清除
    state.reloading = true;
    if (showLoading) {
      state.items.clear();
      state.hasMore.value = false;
      state.page = 0;
      state.loadKind.value = MSXCorporateActionLoadKind.loading;
    }
    try {
      final result = await _fetch(tab, page: 1);
      if (id != state.requestId) return MSXCorporateActionLoadResult.stale;
      // 响应体缺失视为失败，不能当作空列表展示
      if (result == null) throw StateError('公司行动列表响应为空');
      state.items.assignAll(result.items);
      state.page = 1;
      state.hasMore.value = result.hasMore;
      state.loadKind.value = MSXCorporateActionLoadKind.success;
      state.reloading = false;
      return MSXCorporateActionLoadResult(
          applied: true, success: true, hasMore: result.hasMore);
    } catch (error) {
      if (id != state.requestId) return MSXCorporateActionLoadResult.stale;
      state.reloading = false;
      logger.e('公司行动列表加载失败 tab=${tab.value}, 异常类型: ${error.runtimeType}');
      // 下拉刷新失败保留旧列表；没有旧数据时进入失败态供重试
      if (state.items.isEmpty) {
        state.loadKind.value = MSXCorporateActionLoadKind.failed;
      }
      return MSXCorporateActionLoadResult(
          applied: true, success: false, hasMore: state.hasMore.value);
    }
  }

  /// 加载下一页，追加到列表末尾。没有更多或正在翻页时直接返回。
  Future<MSXCorporateActionLoadResult> loadMore(
      MSXCorporateActionTab tab) async {
    final state = stateOf(tab);
    // 重载进行中也拒绝翻页：此时 page、hasMore 还保留着旧值，单靠它们放行会和刷新冲突
    if (!state.hasMore.value ||
        state.loadingMore ||
        state.reloading ||
        state.page == 0) {
      return MSXCorporateActionLoadResult(
          applied: false, success: true, hasMore: state.hasMore.value);
    }
    state.loadingMore = true;
    final id = ++state.requestId;
    final nextPage = state.page + 1;
    try {
      final result = await _fetch(tab, page: nextPage);
      if (id != state.requestId) return MSXCorporateActionLoadResult.stale;
      if (result == null) throw StateError('公司行动列表响应为空');
      // 按 id 去重：翻页期间数据变化可能让相邻页出现重复记录
      final existing = state.items.map((e) => e.id).toSet();
      state.items.addAll(result.items.where((e) => !existing.contains(e.id)));
      state.page = nextPage;
      state.hasMore.value = result.hasMore;
      state.loadingMore = false;
      return MSXCorporateActionLoadResult(
          applied: true, success: true, hasMore: result.hasMore);
    } catch (error) {
      if (id != state.requestId) return MSXCorporateActionLoadResult.stale;
      state.loadingMore = false;
      logger.e(
          '公司行动列表翻页失败 tab=${tab.value}, page=$nextPage, 异常类型: ${error.runtimeType}');
      return MSXCorporateActionLoadResult(
          applied: true, success: false, hasMore: state.hasMore.value);
    }
  }

  /// 应用新的筛选条件：两个 Tab 都重置，当前可见的 Tab 立即重新加载，
  /// 另一个 Tab 在切换过去时再按新条件加载。条件没有变化时不重复请求。
  Future<void> applyFilter(
    MSXCorporateActionFilter filter, {
    required MSXCorporateActionTab visibleTab,
  }) async {
    if (filter == _filter) return;
    _filter = filter;
    for (final tab in MSXCorporateActionTab.values) {
      if (tab == visibleTab) continue;
      // 使另一个 Tab 的在途请求失效（含翻页），并标记为未加载
      final state = stateOf(tab);
      state.requestId++;
      state.started = false;
      state.loadingMore = false;
      state.reloading = false;
      state.page = 0;
      state.items.clear();
      state.hasMore.value = false;
      state.loadKind.value = MSXCorporateActionLoadKind.loading;
    }
    await reload(visibleTab);
  }

  Future<MSXCorporateActionPageResult?> _fetch(
    MSXCorporateActionTab tab, {
    required int page,
  }) {
    // 时间范围按美东自然日换算成 yyyy-MM-dd，每次请求时按当前时间计算，避免页面停留过久后范围过期
    final range = MSXCorporateActionRepository.dateRange(_filter.time);
    return _repository.getRecords(
      tab: tab,
      type: MSXCorporateActionRepository.typeParam(_filter.event),
      startDate: range.startDate,
      endDate: range.endDate,
      page: page,
      size: pageSize,
    );
  }

  /// 页面销毁时调用：让在途请求返回后被丢弃，避免继续写入状态。
  void disposeRequests() {
    ongoing.requestId++;
    finished.requestId++;
  }

  @override
  void onClose() {
    disposeRequests();
    super.onClose();
  }
}
