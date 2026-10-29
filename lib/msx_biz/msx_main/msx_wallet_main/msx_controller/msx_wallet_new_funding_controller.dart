import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 新资金账户页面状态。余额来自 fundAccount/balances，不请求 JuPay。
class MSXWalletNewFundingController extends GetxController {
  MSXWalletNewFundingController({MSXWalletRepository? repository})
      : repository = repository ?? MSXWalletRepository();

  final MSXWalletRepository repository;

  /// 与其他资产页共用眼睛显隐。
  final RxBool isShowAsset = true.obs;

  /// 勾选后隐藏成功且为 0 的 USDT 行。查询失败不隐藏。
  final RxBool hideZeroBalance = false.obs;

  /// 搜索关键字，只在本地过滤固定的 USDT 行。展开和收起由搜索框自己处理。
  final RxString searchKeyword = ''.obs;

  /// 折 U 估值。失败或清空时为 null。
  final RxnString totalUsdtAmount = RxnString();

  /// 折 BTC 估值。服务端没给时为 null，只影响头部。
  final RxnString totalBtcAmount = RxnString();

  /// USDT 数量。成功但没有该币时为 0。失败或清空时为 null。
  final RxnString usdtQuantity = RxnString();

  final Rx<MSXNewFundingBalanceKind> balanceKind =
      MSXNewFundingBalanceKind.cleared.obs;

  int _balanceRequestId = 0;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;

  @override
  void onInit() {
    super.onInit();
    gettingStatus();
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        loadBalance();
      } else {
        clearBalance();
      }
    });
    if (MSXUserInfoManager().isLogin()) {
      loadBalance();
    } else {
      clearBalance();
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

  /// 清除按钮收起搜索框时同步清空关键字，避免列表继续按旧词过滤。
  void clearSearch(String value) {
    searchKeyword.value = value;
  }

  /// 退出登录或未登录时丢掉上一用户余额，页面按 0 展示。
  void clearBalance() {
    _balanceRequestId++;
    _clearAmounts();
    balanceKind.value = MSXNewFundingBalanceKind.cleared;
  }

  /// 拉取资金账户估值和 USDT 数量。旧请求返回后不再覆盖新结果。
  Future<void> loadBalance() async {
    if (!MSXUserInfoManager().isLogin()) {
      clearBalance();
      return;
    }
    final requestId = ++_balanceRequestId;
    try {
      final balances = await repository.getFundAccountBalances();
      if (requestId != _balanceRequestId) {
        return;
      }
      if (!MSXUserInfoManager().isLogin()) {
        clearBalance();
        return;
      }
      // 折 U 估值缺失算失败。没有 USDT 行时数量按 0，不把失败显示成 0。
      if (balances == null) {
        _markBalanceFailed();
        return;
      }
      totalUsdtAmount.value = balances.totalUsdtAmount;
      totalBtcAmount.value = balances.totalBtcAmount;
      usdtQuantity.value = balances.usdtQuantity;
      balanceKind.value = MSXNewFundingBalanceKind.success;
    } catch (error, stackTrace) {
      if (requestId != _balanceRequestId) {
        return;
      }
      _markBalanceFailed();
      debugPrint(
        'MSXWalletNewFundingController loadBalance failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  /// 下拉刷新：等余额请求结束，返回是否成功。未登录按清空处理，不算失败。
  Future<bool> refreshBalance() async {
    await loadBalance();
    return balanceKind.value != MSXNewFundingBalanceKind.failed;
  }

  void _markBalanceFailed() {
    _clearAmounts();
    balanceKind.value = MSXNewFundingBalanceKind.failed;
  }

  void _clearAmounts() {
    totalUsdtAmount.value = null;
    totalBtcAmount.value = null;
    usdtQuantity.value = null;
  }

  /// USDT 是唯一资产。失败仍展示，避免 -- 被隐藏成空列表。隐藏 0 看数量。
  bool get showUsdt {
    return MSXNewFundingBalanceDisplay.showUsdtRow(
      kind: balanceKind.value,
      availableAmount: usdtQuantity.value,
      hideZeroBalance: hideZeroBalance.value,
      searchKeyword: searchKeyword.value,
    );
  }
}
