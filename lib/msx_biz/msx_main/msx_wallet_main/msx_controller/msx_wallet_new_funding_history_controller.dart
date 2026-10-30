import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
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
    required this.applied,
    required this.success,
    required this.hasMore,
    required this.isRefresh,
  });

  /// 已被更新的筛选或翻页替换时为 false，调用方不要改刷新控件。
  final bool applied;
  final bool success;
  final bool hasMore;
  final bool isRefresh;
}

/// 资金流水页状态。随页面创建和销毁，不挂到钱包常驻管理器。
class MSXWalletNewFundingHistoryController extends GetxController {
  MSXWalletNewFundingHistoryController({
    MSXWalletRepository? repository,
    this.onLoadSettled,
  }) : _repository = repository ?? MSXWalletRepository();

  final MSXWalletRepository _repository;

  /// 请求结束后通知页面收起下拉或上拉。页面销毁时清空，避免回调已释放的刷新控件。
  void Function(MSXNewFundingHistoryLoadResult result)? onLoadSettled;

  final records = <MSXNewFundingRecord>[].obs;
  final side = MSXNewFundingRecordSideFilter.all.obs;
  final dateFilter = const MSXNewFundingDateFilter.unlimited().obs;
  final loadKind = MSXNewFundingHistoryLoadKind.loading.obs;
  final hasMore = false.obs;

  int _requestId = 0;

  /// 已成功加载的最后一页，0 表示还没有数据。
  int _page = 0;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;

  @override
  void onInit() {
    super.onInit();
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        reload(replaceWithLoading: true);
      } else {
        _clearSignedOut();
        onLoadSettled?.call(
          const MSXNewFundingHistoryLoadResult(
            applied: true,
            success: true,
            hasMore: false,
            isRefresh: true,
          ),
        );
      }
    });
    if (MSXUserInfoManager().isLogin()) {
      reload(replaceWithLoading: true);
    } else {
      loadKind.value = MSXNewFundingHistoryLoadKind.empty;
    }
  }

  @override
  void onClose() {
    // 丢掉页面销毁后才返回的结果，避免更新已释放的列表。
    _requestId++;
    onLoadSettled = null;
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    super.onClose();
  }

  Future<MSXNewFundingHistoryLoadResult> reload({
    required bool replaceWithLoading,
  }) {
    return _fetch(refresh: true, replaceWithLoading: replaceWithLoading);
  }

  Future<MSXNewFundingHistoryLoadResult> loadMore() {
    if (!hasMore.value || records.isEmpty) {
      const result = MSXNewFundingHistoryLoadResult(
        applied: true,
        success: true,
        hasMore: false,
        isRefresh: false,
      );
      onLoadSettled?.call(result);
      return Future.value(result);
    }
    return _fetch(refresh: false, replaceWithLoading: false);
  }

  Future<MSXNewFundingHistoryLoadResult> changeSide(
    MSXNewFundingRecordSideFilter next,
  ) {
    side.value = next;
    return reload(replaceWithLoading: true);
  }

  /// 清空时间筛选。请求不再带 startTime、endTime，按钮回到「不限时间」。
  Future<MSXNewFundingHistoryLoadResult> clearDate() {
    dateFilter.value = const MSXNewFundingDateFilter.unlimited();
    return reload(replaceWithLoading: true);
  }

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
    return reload(replaceWithLoading: true);
  }

  /// 拉取一页流水。刷新从第 1 页开始；上拉请求下一页，成功后才推进页码，
  /// 失败时下次上拉重试同一页。旧请求返回后丢弃。
  Future<MSXNewFundingHistoryLoadResult> _fetch({
    required bool refresh,
    required bool replaceWithLoading,
  }) async {
    if (!MSXUserInfoManager().isLogin()) {
      _clearSignedOut();
      return _settle(refresh: refresh, success: true, hasMore: false);
    }
    final requestId = ++_requestId;
    if (refresh && replaceWithLoading) {
      records.clear();
      hasMore.value = false;
      loadKind.value = MSXNewFundingHistoryLoadKind.loading;
    }
    final nextPage = refresh ? 1 : _page + 1;
    try {
      final page = await _repository.getFundRecords(
        MSXNewFundingRecordQuery(
          side: side.value,
          startTime: dateFilter.value.startMillis,
          endTime: dateFilter.value.endMillis,
          page: nextPage,
        ),
      );
      if (requestId != _requestId) {
        return _stale(refresh);
      }
      if (page == null) {
        return _fail(refresh);
      }
      if (refresh) {
        records.assignAll(
          MSXNewFundingRecordPage.excludeLoaded(const [], page.items),
        );
      } else {
        records.addAll(
          MSXNewFundingRecordPage.excludeLoaded(records, page.items),
        );
      }
      _page = nextPage;
      // 去重后本页可能一条都不剩，是否还有下一页仍以服务端为准。
      hasMore.value = page.hasNext;
      loadKind.value = records.isEmpty
          ? MSXNewFundingHistoryLoadKind.empty
          : MSXNewFundingHistoryLoadKind.success;
      return _settle(
        refresh: refresh,
        success: true,
        hasMore: hasMore.value,
      );
    } catch (error, stackTrace) {
      if (requestId != _requestId) {
        return _stale(refresh);
      }
      debugPrint(
        'MSXWalletNewFundingHistoryController load failed: ${error.runtimeType}\n$stackTrace',
      );
      return _fail(refresh);
    }
  }

  /// 刷新失败且没有旧数据时才进入失败态。上拉失败保留已有列表，方便再次加载。
  MSXNewFundingHistoryLoadResult _fail(bool refresh) {
    if (refresh && records.isEmpty) {
      loadKind.value = MSXNewFundingHistoryLoadKind.failed;
      hasMore.value = false;
    }
    return _settle(
      refresh: refresh,
      success: false,
      hasMore: hasMore.value,
    );
  }

  MSXNewFundingHistoryLoadResult _stale(bool refresh) {
    return MSXNewFundingHistoryLoadResult(
      applied: false,
      success: false,
      hasMore: hasMore.value,
      isRefresh: refresh,
    );
  }

  MSXNewFundingHistoryLoadResult _settle({
    required bool refresh,
    required bool success,
    required bool hasMore,
  }) {
    final result = MSXNewFundingHistoryLoadResult(
      applied: true,
      success: success,
      hasMore: hasMore,
      isRefresh: refresh,
    );
    onLoadSettled?.call(result);
    return result;
  }

  /// 退出登录后丢掉进行中的请求和上一用户的记录。
  void _clearSignedOut() {
    _requestId++;
    _page = 0;
    records.clear();
    hasMore.value = false;
    loadKind.value = MSXNewFundingHistoryLoadKind.empty;
  }
}
