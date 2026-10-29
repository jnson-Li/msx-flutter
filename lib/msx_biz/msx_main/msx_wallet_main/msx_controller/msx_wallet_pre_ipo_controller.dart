import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_api.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_display.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// Pre-IPO 资产页状态。三个列表和总估值分开请求，估值失败保持 --。
class MSXWalletPreIpoController extends GetxController {
  MSXWalletPreIpoController({MSXWalletRepository? repository})
      : repository = repository ?? MSXWalletRepository();

  final MSXWalletRepository repository;

  /// 与其他资产页共用眼睛显隐。
  final RxBool isShowAsset = true.obs;

  /// 持仓看余额，申购看认购金额，赎回看赎回金额。
  final RxBool hideZeroBalance = false.obs;

  /// 搜索标的；申购和赎回再匹配订单号。
  final RxString searchKeyword = ''.obs;

  final RxList<MSXPreIpoHolding> holdings = <MSXPreIpoHolding>[].obs;
  final RxList<MSXPreIpoSubscribeOrder> subscribes =
      <MSXPreIpoSubscribeOrder>[].obs;
  final RxList<MSXPreIpoRedeemOrder> redeems = <MSXPreIpoRedeemOrder>[].obs;

  /// 某一列表解析或请求失败。和空列表分开，避免失败被看成暂无资产。
  final RxBool holdingFailed = false.obs;
  final RxBool subscribeFailed = false.obs;
  final RxBool redeemFailed = false.obs;

  /// 当前已加载页之后还有记录。滑到底再请求，失败的下一页不覆盖已有列表。
  final RxBool holdingHasMore = false.obs;
  final RxBool subscribeHasMore = false.obs;
  final RxBool redeemHasMore = false.obs;
  final RxBool holdingLoadingMore = false.obs;
  final RxBool subscribeLoadingMore = false.obs;
  final RxBool redeemLoadingMore = false.obs;

  /// 估值接口返回的 USDT 合计。失败或未登录时为 null，页面显示 --。
  final RxnString totalUsdtAmount = RxnString();

  /// 估值接口返回的 BTC 合计。失败或未登录时为 null，切到 BTC 时显示 --。
  final RxnString totalBtcAmount = RxnString();

  /// 未登录和查询失败都显示 --，不用 0 代替，也不汇总持仓列表。
  final Rx<MSXNewFundingBalanceKind> balanceKind =
      MSXNewFundingBalanceKind.failed.obs;

  int _generation = 0;
  int _holdingPage = 0;
  int _subscribePage = 0;
  int _redeemPage = 0;
  bool _holdingRefreshing = false;
  bool _subscribeRefreshing = false;
  bool _redeemRefreshing = false;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;

  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        loadLists();
      } else {
        clearLists();
      }
    });
    if (MSXUserInfoManager().isLogin()) {
      loadLists();
    } else {
      clearLists();
    }
  }

  @override
  void onClose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    super.onClose();
  }

  /// 读取资产金额显隐，供 Tab 切换时同步。
  void gettingStatus() {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      isShowAsset.value = value ?? true;
    });
  }

  /// 切换金额显隐并写回现有偏好。
  void changeAssetStatus() {
    final next = !isShowAsset.value;
    isShowAsset.value = next;
    MSXWalletPrefs.setAssetIsEyes(next);
  }

  void toggleHideZero() {
    hideZeroBalance.value = !hideZeroBalance.value;
  }

  void updateSearch(String value) {
    searchKeyword.value = value;
  }

  /// 清除按钮收起搜索框时同步清空关键字。
  void clearSearch(String value) {
    searchKeyword.value = value;
  }

  /// 退出登录丢掉上一用户的列表和估值。头部仍显示 --。
  void clearLists() {
    _generation++;
    holdings.clear();
    subscribes.clear();
    redeems.clear();
    holdingFailed.value = false;
    subscribeFailed.value = false;
    redeemFailed.value = false;
    _resetPaging();
    _failValuation();
  }

  void _resetPaging() {
    _holdingPage = 0;
    _subscribePage = 0;
    _redeemPage = 0;
    holdingHasMore.value = false;
    subscribeHasMore.value = false;
    redeemHasMore.value = false;
    holdingLoadingMore.value = false;
    subscribeLoadingMore.value = false;
    redeemLoadingMore.value = false;
  }

  /// 估值和三个列表各记一次结果。一边失败不改另外两边。
  Future<void> loadLists() async {
    if (!MSXUserInfoManager().isLogin()) {
      clearLists();
      return;
    }
    final generation = ++_generation;
    await Future.wait([
      _loadValuation(generation),
      _loadHoldings(generation),
      _loadSubscriptions(generation),
      _loadRedemptions(generation),
    ]);
  }

  /// 子列表下拉刷新：估值和三个列表一起重新请求，返回当前子列表是否加载成功。
  /// 未登录按清空处理，不算失败。
  Future<bool> refreshTab(MSXPreIpoListTab tab) async {
    await loadLists();
    switch (tab) {
      case MSXPreIpoListTab.holding:
        return !holdingFailed.value;
      case MSXPreIpoListTab.subscribe:
        return !subscribeFailed.value;
      case MSXPreIpoListTab.redeem:
        return !redeemFailed.value;
    }
  }

  /// 总余额只信估值接口。失败保留 --，不把持仓列表里回退到成本的估值加总。
  Future<void> _loadValuation(int generation) async {
    try {
      final valuation = await repository.getPreIpoValuation();
      if (!_isCurrent(generation)) {
        return;
      }
      if (valuation == null) {
        _failValuation();
        return;
      }
      totalUsdtAmount.value = valuation.totalUsdtAmount;
      totalBtcAmount.value = valuation.totalBtcAmount;
      balanceKind.value = MSXNewFundingBalanceKind.success;
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) {
        return;
      }
      _failValuation();
      debugPrint(
        'MSXWalletPreIpoController loadValuation failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  /// 滑到列表底部时拉下一页。刷新进行中或没有更多时不请求。
  void loadMore(MSXPreIpoListTab tab) {
    if (!MSXUserInfoManager().isLogin()) {
      return;
    }
    switch (tab) {
      case MSXPreIpoListTab.holding:
        if (_holdingRefreshing ||
            holdingLoadingMore.value ||
            !holdingHasMore.value) {
          return;
        }
        _loadHoldings(_generation, refresh: false);
        break;
      case MSXPreIpoListTab.subscribe:
        if (_subscribeRefreshing ||
            subscribeLoadingMore.value ||
            !subscribeHasMore.value) {
          return;
        }
        _loadSubscriptions(_generation, refresh: false);
        break;
      case MSXPreIpoListTab.redeem:
        if (_redeemRefreshing ||
            redeemLoadingMore.value ||
            !redeemHasMore.value) {
          return;
        }
        _loadRedemptions(_generation, refresh: false);
        break;
    }
  }

  Future<void> _loadHoldings(int generation, {bool refresh = true}) async {
    if (refresh) {
      _holdingRefreshing = true;
      holdingLoadingMore.value = false;
    } else {
      holdingLoadingMore.value = true;
    }
    final pageIndex = refresh ? 1 : _holdingPage + 1;
    try {
      final page = await repository.getPreIpoAssets(pageIndex: pageIndex);
      if (!_isCurrent(generation)) {
        return;
      }
      if (page == null) {
        if (refresh) {
          _failHoldings();
        }
        return;
      }
      if (refresh) {
        holdings.assignAll(page.items);
      } else if (page.items.isNotEmpty) {
        holdings.addAll(page.items);
      }
      _holdingPage = pageIndex;
      holdingHasMore.value = MSXPreIpoDisplay.hasNextPage(
        count: page.count,
        pageIndex: pageIndex,
        pageSize: MSXPreIpoQuery.pageSize,
        itemCount: page.items.length,
      );
      holdingFailed.value = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) {
        return;
      }
      if (refresh) {
        _failHoldings();
      }
      debugPrint(
        'MSXWalletPreIpoController loadHoldings failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      if (generation == _generation) {
        if (refresh) {
          _holdingRefreshing = false;
        } else {
          holdingLoadingMore.value = false;
        }
      }
    }
  }

  Future<void> _loadSubscriptions(int generation, {bool refresh = true}) async {
    if (refresh) {
      _subscribeRefreshing = true;
      subscribeLoadingMore.value = false;
    } else {
      subscribeLoadingMore.value = true;
    }
    final pageIndex = refresh ? 1 : _subscribePage + 1;
    try {
      final page =
          await repository.getPreIpoSubscriptions(pageIndex: pageIndex);
      if (!_isCurrent(generation)) {
        return;
      }
      if (page == null) {
        if (refresh) {
          _failSubscriptions();
        }
        return;
      }
      if (refresh) {
        subscribes.assignAll(page.items);
      } else if (page.items.isNotEmpty) {
        subscribes.addAll(page.items);
      }
      _subscribePage = pageIndex;
      subscribeHasMore.value = MSXPreIpoDisplay.hasNextPage(
        count: page.count,
        pageIndex: pageIndex,
        pageSize: MSXPreIpoQuery.pageSize,
        itemCount: page.items.length,
      );
      subscribeFailed.value = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) {
        return;
      }
      if (refresh) {
        _failSubscriptions();
      }
      debugPrint(
        'MSXWalletPreIpoController loadSubscriptions failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      if (generation == _generation) {
        if (refresh) {
          _subscribeRefreshing = false;
        } else {
          subscribeLoadingMore.value = false;
        }
      }
    }
  }

  Future<void> _loadRedemptions(int generation, {bool refresh = true}) async {
    if (refresh) {
      _redeemRefreshing = true;
      redeemLoadingMore.value = false;
    } else {
      redeemLoadingMore.value = true;
    }
    final pageIndex = refresh ? 1 : _redeemPage + 1;
    try {
      final page = await repository.getPreIpoRedemptions(pageIndex: pageIndex);
      if (!_isCurrent(generation)) {
        return;
      }
      if (page == null) {
        if (refresh) {
          _failRedemptions();
        }
        return;
      }
      if (refresh) {
        redeems.assignAll(page.items);
      } else if (page.items.isNotEmpty) {
        redeems.addAll(page.items);
      }
      _redeemPage = pageIndex;
      redeemHasMore.value = MSXPreIpoDisplay.hasNextPage(
        count: page.count,
        pageIndex: pageIndex,
        pageSize: MSXPreIpoQuery.pageSize,
        itemCount: page.items.length,
      );
      redeemFailed.value = false;
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) {
        return;
      }
      if (refresh) {
        _failRedemptions();
      }
      debugPrint(
        'MSXWalletPreIpoController loadRedemptions failed: ${error.runtimeType}\n$stackTrace',
      );
    } finally {
      if (generation == _generation) {
        if (refresh) {
          _redeemRefreshing = false;
        } else {
          redeemLoadingMore.value = false;
        }
      }
    }
  }

  bool _isCurrent(int generation) {
    if (generation != _generation) {
      return false;
    }
    if (!MSXUserInfoManager().isLogin()) {
      clearLists();
      return false;
    }
    return true;
  }

  void _failValuation() {
    totalUsdtAmount.value = null;
    totalBtcAmount.value = null;
    balanceKind.value = MSXNewFundingBalanceKind.failed;
  }

  void _failHoldings() {
    holdings.clear();
    holdingFailed.value = true;
    holdingHasMore.value = false;
    _holdingPage = 0;
  }

  void _failSubscriptions() {
    subscribes.clear();
    subscribeFailed.value = true;
    subscribeHasMore.value = false;
    _subscribePage = 0;
  }

  void _failRedemptions() {
    redeems.clear();
    redeemFailed.value = true;
    redeemHasMore.value = false;
    _redeemPage = 0;
  }

  List<MSXPreIpoHolding> get visibleHoldings {
    return MSXPreIpoDisplay.visibleHoldings(
      items: holdings.toList(),
      hideZeroBalance: hideZeroBalance.value,
      searchKeyword: searchKeyword.value,
    );
  }

  List<MSXPreIpoSubscribeOrder> get visibleSubscribes {
    return MSXPreIpoDisplay.visibleSubscribes(
      items: subscribes.toList(),
      hideZeroBalance: hideZeroBalance.value,
      searchKeyword: searchKeyword.value,
    );
  }

  List<MSXPreIpoRedeemOrder> get visibleRedeems {
    return MSXPreIpoDisplay.visibleRedeems(
      items: redeems.toList(),
      hideZeroBalance: hideZeroBalance.value,
      searchKeyword: searchKeyword.value,
    );
  }
}
