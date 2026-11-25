import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

enum MSXNewFundingHistoryLoadKind {
  loading,
  success,
  empty,
  failed,
}

class MSXNewFundingHistoryLoadResult {
  const MSXNewFundingHistoryLoadResult({
    required this.tab,
    required this.applied,
    required this.success,
    required this.hasMore,
    required this.isRefresh,
  });

  final MSXFundingHistoryTab tab;

  /// 已被更新的筛选或翻页替换时为 false，调用方不要改刷新控件。
  final bool applied;
  final bool success;
  final bool hasMore;
  final bool isRefresh;
}

/// 单个业务 Tab 的独立分页与列表状态。
class _FundingHistoryTabBucket {
  final items = <MSXFundingHistoryItem>[].obs;
  final loadKind = MSXNewFundingHistoryLoadKind.empty.obs;
  final hasMore = false.obs;

  int requestId = 0;

  /// 页码分页已成功加载的最后一页（0 表示未加载）。
  int page = 0;

  /// 划转游标分页下一页起点 ID。
  String? lastCursorId;

  /// 该 Tab 已对齐的时间筛选代数，-1 表示尚未加载。
  int loadedFilterVersion = -1;

  /// 该 Tab 当前正在请求中的时间筛选代数，-1 表示无进行中的刷新请求。
  int loadingFilterVersion = -1;
}

/// 资金记录页状态：管理 10 个业务 Tab 的懒加载、页码/游标分页及共享时间筛选。
/// 随页面创建和销毁，不挂到钱包常驻管理器。
class MSXWalletNewFundingHistoryController extends GetxController {
  MSXWalletNewFundingHistoryController({
    MSXWalletRepository? repository,
    MSXCorporateActionRepository? corporateActionRepository,
    MSXFundingHistoryTab initialTab = MSXFundingHistoryTab.overview,
    this.onLoadSettled,
  })  : _repository = repository ?? MSXWalletRepository(),
        _corporateActionRepository =
            corporateActionRepository ?? MSXCorporateActionRepository(),
        activeTab = initialTab.obs;

  final MSXWalletRepository _repository;

  /// 公司行动现金流水（C-5）不属于钱包接口，单独注入，测试可替换为假仓库。
  final MSXCorporateActionRepository _corporateActionRepository;

  /// 请求结束后通知页面收起对应 Tab 的下拉或上拉。页面销毁时清空，避免回调已释放控件。
  void Function(MSXNewFundingHistoryLoadResult result)? onLoadSettled;

  final Rx<MSXFundingHistoryTab> activeTab;
  final dateFilter = const MSXNewFundingDateFilter.unlimited().obs;

  final Map<MSXFundingHistoryTab, _FundingHistoryTabBucket> _buckets = {
    for (final tab in MSXFundingHistoryTab.values)
      tab: _FundingHistoryTabBucket(),
  };

  int _filterVersion = 0;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;

  RxList<MSXFundingHistoryItem> itemsOf(MSXFundingHistoryTab tab) =>
      _buckets[tab]!.items;

  Rx<MSXNewFundingHistoryLoadKind> loadKindOf(MSXFundingHistoryTab tab) =>
      _buckets[tab]!.loadKind;

  RxBool hasMoreOf(MSXFundingHistoryTab tab) => _buckets[tab]!.hasMore;

  @override
  void onInit() {
    super.onInit();
    // 空投 Tab 暂无独立查询接口，初始化直接置为空状态。
    _buckets[MSXFundingHistoryTab.airdrop]!.loadKind.value =
        MSXNewFundingHistoryLoadKind.empty;

    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        _invalidateInactiveTabs();
        reload(tab: activeTab.value, replaceWithLoading: true);
      } else {
        _clearSignedOut();
        for (final tab in MSXFundingHistoryTab.values) {
          onLoadSettled?.call(
            MSXNewFundingHistoryLoadResult(
              tab: tab,
              applied: true,
              success: true,
              hasMore: false,
              isRefresh: true,
            ),
          );
        }
      }
    });

    if (MSXUserInfoManager().isLogin()) {
      reload(tab: activeTab.value, replaceWithLoading: true);
    } else {
      for (final bucket in _buckets.values) {
        bucket.loadKind.value = MSXNewFundingHistoryLoadKind.empty;
      }
    }
  }

  @override
  void onClose() {
    // 递增各 Tab 请求令牌，丢弃页面销毁后才返回的异步结果。
    for (final bucket in _buckets.values) {
      bucket.requestId++;
    }
    onLoadSettled = null;
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    super.onClose();
  }

  /// 确保指定 Tab 在当前时间筛选代数下已加载或正在加载，防止横滑与切换重复发请求。
  Future<MSXNewFundingHistoryLoadResult?> ensureLoaded(
    MSXFundingHistoryTab tab,
  ) {
    final bucket = _buckets[tab]!;
    if (bucket.loadedFilterVersion != _filterVersion &&
        bucket.loadingFilterVersion != _filterVersion) {
      return reload(tab: tab, replaceWithLoading: true);
    }
    return Future.value(null);
  }

  /// 切换当前激活 Tab；若目标 Tab 尚未加载或时间筛选已变更，自动触发懒加载。
  Future<MSXNewFundingHistoryLoadResult?> selectTab(MSXFundingHistoryTab tab) {
    activeTab.value = tab;
    return ensureLoaded(tab);
  }

  Future<MSXNewFundingHistoryLoadResult> reload({
    MSXFundingHistoryTab? tab,
    required bool replaceWithLoading,
  }) {
    final target = tab ?? activeTab.value;
    return _fetch(
      tab: target,
      refresh: true,
      replaceWithLoading: replaceWithLoading,
    );
  }

  Future<MSXNewFundingHistoryLoadResult> loadMore({
    MSXFundingHistoryTab? tab,
  }) {
    final target = tab ?? activeTab.value;
    final bucket = _buckets[target]!;
    if (!bucket.hasMore.value || bucket.items.isEmpty) {
      final result = MSXNewFundingHistoryLoadResult(
        tab: target,
        applied: true,
        success: true,
        hasMore: false,
        isRefresh: false,
      );
      onLoadSettled?.call(result);
      return Future.value(result);
    }
    return _fetch(
      tab: target,
      refresh: false,
      replaceWithLoading: false,
    );
  }

  /// 清空时间筛选：按钮恢复「不限时间」，立即刷新当前 Tab 并使其余已加载 Tab 失效。
  Future<MSXNewFundingHistoryLoadResult> clearDate() {
    dateFilter.value = const MSXNewFundingDateFilter.unlimited();
    _invalidateInactiveTabs();
    return reload(tab: activeTab.value, replaceWithLoading: true);
  }

  /// 应用时间区间筛选：同步更新筛选版本，避免切到其他 Tab 时残留旧时间段数据。
  Future<MSXNewFundingHistoryLoadResult> applyDate({
    required MSXNewFundingDateFilterKind kind,
    required DateTime start,
    required DateTime end,
  }) {
    dateFilter.value = MSXNewFundingDateFilter(
      kind: kind,
      start: start,
      end: end,
    );
    _invalidateInactiveTabs();
    return reload(tab: activeTab.value, replaceWithLoading: true);
  }

  void _invalidateInactiveTabs() {
    _filterVersion++;
    final current = activeTab.value;
    for (final entry in _buckets.entries) {
      if (entry.key == current) {
        continue;
      }
      final bucket = entry.value;
      bucket.requestId++;
      bucket.page = 0;
      bucket.lastCursorId = null;
      bucket.items.clear();
      bucket.hasMore.value = false;
      bucket.loadedFilterVersion = -1;
      bucket.loadingFilterVersion = -1;
      // 非当前 Tab 在后台保持静默空状态，避免保活子树在屏外持续运行加载动画。
      bucket.loadKind.value = MSXNewFundingHistoryLoadKind.empty;
    }
  }

  /// 按业务 Tab 分发请求：处理页码分页（流水/充值/提现）、游标分页（划转）与空投空状态。
  Future<MSXNewFundingHistoryLoadResult> _fetch({
    required MSXFundingHistoryTab tab,
    required bool refresh,
    required bool replaceWithLoading,
  }) async {
    final bucket = _buckets[tab]!;
    if (!MSXUserInfoManager().isLogin()) {
      _clearSignedOut();
      return _settle(tab: tab, refresh: refresh, success: true, hasMore: false);
    }

    if (tab == MSXFundingHistoryTab.airdrop) {
      bucket.requestId++;
      bucket.items.clear();
      bucket.hasMore.value = false;
      bucket.loadKind.value = MSXNewFundingHistoryLoadKind.empty;
      bucket.loadedFilterVersion = _filterVersion;
      bucket.loadingFilterVersion = -1;
      return _settle(tab: tab, refresh: refresh, success: true, hasMore: false);
    }

    final requestId = ++bucket.requestId;
    final requestFilterVersion = _filterVersion;
    if (refresh) {
      bucket.loadingFilterVersion = requestFilterVersion;
    }
    if (refresh && replaceWithLoading) {
      bucket.items.clear();
      bucket.hasMore.value = false;
      bucket.loadKind.value = MSXNewFundingHistoryLoadKind.loading;
    }

    final filter = dateFilter.value;
    final startMillis = filter.startMillis;
    final endMillis = filter.endMillis;

    try {
      if (tab.usesFundRecordsEndpoint) {
        final nextPage = refresh ? 1 : bucket.page + 1;
        final page = await _repository.getFundRecords(
          MSXNewFundingRecordQuery(
            bizScene: tab.fundRecordsBizScene,
            startTime: startMillis,
            endTime: endMillis,
            page: nextPage,
          ),
        );
        if (requestId != bucket.requestId) {
          return _stale(tab, refresh);
        }
        if (page == null) {
          return _fail(tab, refresh);
        }
        final incoming = [
          for (final record in page.items) MSXFundingHistoryFundItem(record),
        ];
        _applyPageItems(bucket, refresh: refresh, incoming: incoming);
        bucket.page = nextPage;
        bucket.hasMore.value = page.hasNext;
      } else if (tab == MSXFundingHistoryTab.deposit) {
        final nextPage = refresh ? 1 : bucket.page + 1;
        final page = await _repository.getFundingDepositOrders(
          MSXFundingWalletOrderQuery(
            startTime: startMillis,
            endTime: endMillis,
            page: nextPage,
          ),
        );
        if (requestId != bucket.requestId) {
          return _stale(tab, refresh);
        }
        if (page == null) {
          return _fail(tab, refresh);
        }
        final incoming = [
          for (final record in page.items) MSXFundingHistoryDepositItem(record),
        ];
        _applyPageItems(bucket, refresh: refresh, incoming: incoming);
        bucket.page = nextPage;
        bucket.hasMore.value = page.hasNext;
      } else if (tab == MSXFundingHistoryTab.withdraw) {
        final nextPage = refresh ? 1 : bucket.page + 1;
        final page = await _repository.getFundingWithdrawOrders(
          MSXFundingWalletOrderQuery(
            startTime: startMillis,
            endTime: endMillis,
            page: nextPage,
          ),
        );
        if (requestId != bucket.requestId) {
          return _stale(tab, refresh);
        }
        if (page == null) {
          return _fail(tab, refresh);
        }
        final incoming = [
          for (final record in page.items)
            MSXFundingHistoryWithdrawItem(record),
        ];
        _applyPageItems(bucket, refresh: refresh, incoming: incoming);
        bucket.page = nextPage;
        bucket.hasMore.value = page.hasNext;
      } else if (tab == MSXFundingHistoryTab.corporateAction) {
        // 公司行动 Tab：C-5 现金流水，页码分页，只列已到账记录；时间筛选以毫秒时间戳传给接口
        final nextPage = refresh ? 1 : bucket.page + 1;
        final page = await _corporateActionRepository.getCashFlows(
          startTime: startMillis,
          endTime: endMillis,
          page: nextPage,
        );
        if (requestId != bucket.requestId) {
          return _stale(tab, refresh);
        }
        if (page == null) {
          return _fail(tab, refresh);
        }
        _applyPageItems(bucket, refresh: refresh, incoming: page.items);
        bucket.page = nextPage;
        bucket.hasMore.value = page.hasNext;
      } else if (tab == MSXFundingHistoryTab.transfer) {
        final fromId = refresh ? null : bucket.lastCursorId;
        final page = await _repository.getFundingTransferRecords(
          MSXFundingTransferQuery(
            fromId: fromId,
            startTime: startMillis,
            endTime: endMillis,
          ),
        );
        if (requestId != bucket.requestId) {
          return _stale(tab, refresh);
        }
        if (page == null) {
          return _fail(tab, refresh);
        }
        final incoming = [
          for (final record in page.items)
            MSXFundingHistoryTransferItem(record),
        ];
        _applyPageItems(bucket, refresh: refresh, incoming: incoming);
        final nextCursor = _lastNonEmptyId(page.items.map((e) => e.id));
        if (refresh) {
          bucket.lastCursorId = nextCursor;
        } else if (nextCursor != null) {
          bucket.lastCursorId = nextCursor;
        }
        // 没有可用游标时无法继续向后翻页，防止重复拉取第一页造成死循环。
        bucket.hasMore.value =
            page.hasNext && (bucket.lastCursorId?.isNotEmpty ?? false);
      }

      bucket.loadedFilterVersion = requestFilterVersion;
      bucket.loadingFilterVersion = -1;
      bucket.loadKind.value = bucket.items.isEmpty
          ? MSXNewFundingHistoryLoadKind.empty
          : MSXNewFundingHistoryLoadKind.success;
      return _settle(
        tab: tab,
        refresh: refresh,
        success: true,
        hasMore: bucket.hasMore.value,
      );
    } catch (error, stackTrace) {
      if (requestId != bucket.requestId) {
        return _stale(tab, refresh);
      }
      debugPrint(
        'MSXWalletNewFundingHistoryController($tab) load failed: ${error.runtimeType}\n$stackTrace',
      );
      return _fail(tab, refresh);
    }
  }

  void _applyPageItems(
    _FundingHistoryTabBucket bucket, {
    required bool refresh,
    required List<MSXFundingHistoryItem> incoming,
  }) {
    if (refresh) {
      bucket.items.assignAll(excludeLoadedFundingItems(const [], incoming));
    } else {
      bucket.items.addAll(excludeLoadedFundingItems(bucket.items, incoming));
    }
  }

  String? _lastNonEmptyId(Iterable<String?> ids) {
    String? result;
    for (final id in ids) {
      if (id != null && id.isNotEmpty) {
        result = id;
      }
    }
    return result;
  }

  /// 刷新失败且没有旧数据时才进入失败态。上拉失败保留已有列表，方便再次加载。
  MSXNewFundingHistoryLoadResult _fail(
    MSXFundingHistoryTab tab,
    bool refresh,
  ) {
    final bucket = _buckets[tab]!;
    if (refresh) {
      bucket.loadingFilterVersion = -1;
    }
    if (refresh && bucket.items.isEmpty) {
      bucket.loadKind.value = MSXNewFundingHistoryLoadKind.failed;
      bucket.hasMore.value = false;
    }
    return _settle(
      tab: tab,
      refresh: refresh,
      success: false,
      hasMore: bucket.hasMore.value,
    );
  }

  MSXNewFundingHistoryLoadResult _stale(
    MSXFundingHistoryTab tab,
    bool refresh,
  ) {
    return MSXNewFundingHistoryLoadResult(
      tab: tab,
      applied: false,
      success: false,
      hasMore: _buckets[tab]!.hasMore.value,
      isRefresh: refresh,
    );
  }

  MSXNewFundingHistoryLoadResult _settle({
    required MSXFundingHistoryTab tab,
    required bool refresh,
    required bool success,
    required bool hasMore,
  }) {
    final result = MSXNewFundingHistoryLoadResult(
      tab: tab,
      applied: true,
      success: success,
      hasMore: hasMore,
      isRefresh: refresh,
    );
    onLoadSettled?.call(result);
    return result;
  }

  /// 退出登录后丢掉进行中的请求和上一用户在全部 Tab 下的记录。
  void _clearSignedOut() {
    _filterVersion++;
    for (final bucket in _buckets.values) {
      bucket.requestId++;
      bucket.page = 0;
      bucket.lastCursorId = null;
      bucket.loadedFilterVersion = -1;
      bucket.loadingFilterVersion = -1;
      bucket.items.clear();
      bucket.hasMore.value = false;
      bucket.loadKind.value = MSXNewFundingHistoryLoadKind.empty;
    }
  }
}
