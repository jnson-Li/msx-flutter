import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:get/get.dart';

/// 合约角标提醒数据管理服务
class MSXFutureCouponBadgeService extends GetxService {
  static MSXFutureCouponBadgeService get instance =>
      Get.find<MSXFutureCouponBadgeService>();

  MSXFutureCouponBadgeService({
    MSXCouponCenterRepository? repository,
    Future<List<String>> Function()? loadCouponBalances,
    Future<String?> Function()? readTipClosedDate,
    Future<bool> Function(String)? writeTipClosedDate,
  })  : _repository = repository ?? MSXCouponCenterRepository(),
        _loadCouponBalances = loadCouponBalances ?? _defaultLoadCouponBalances,
        _readTipClosedDate = readTipClosedDate ??
            (() => MSXMMKVUtil.getStringAsync(_keyTipClosedDate)),
        _writeTipClosedDate = writeTipClosedDate ??
            ((date) => MSXMMKVUtil.setStringAsync(_keyTipClosedDate, date));

  final MSXCouponCenterRepository _repository;
  final Future<List<String>> Function() _loadCouponBalances;
  final Future<String?> Function() _readTipClosedDate;
  final Future<bool> Function(String) _writeTipClosedDate;
  String? _badgeSession;
  int _refreshVersion = 0;

  String? get _currentSession {
    final user = MSXUserInfoManager().getUserInfo();
    final token = user?.token;
    if (user == null || token == null || token.isEmpty) return null;
    return '${user.userId}:${user.accountId}:$token';
  }

  static Future<List<String>> _defaultLoadCouponBalances() async {
    final repository = MSXFuturesRepository(type: MSXKlineMarketType.uType);
    final balances = await repository.allBanlanceList();
    return balances.map((balance) => balance.coupon).toList();
  }

  /// 角标提醒数据
  final Rx<MSXFutureCouponBadgeModel?> badgeData =
      Rx<MSXFutureCouponBadgeModel?>(null);

  /// 可用卡券列表
  final RxList<MSXCouponCenterCouponModel> availableCoupons =
      <MSXCouponCenterCouponModel>[].obs;

  /// 是否正在加载
  final RxBool isLoading = false.obs;

  /// 是否有抵扣金
  final RxBool hasCouponBalance = false.obs;

  /// 是否应该显示提醒tips（响应式，会检查关闭状态）
  final RxBool shouldShowTipRx = false.obs;

  /// 存储key：提醒tips关闭日期（UTC日期字符串）
  static const String _keyTipClosedDate = 'futures_coupon_tip_closed_date';

  /// 是否显示角标（响应式）
  RxBool get hasBadgeRx {
    return RxBool(_hasAvailableCoupons());
  }

  /// 是否显示角标（同步方法，不检查关闭状态）
  bool get hasBadge {
    // 检查前置条件：登录且开通合约
    if (!MSXUserInfoManager().isLogin()) {
      return false;
    }
    // 检查是否有可用卡券（体验金、赠金、抵扣金）
    return _hasAvailableCoupons();
  }

  /// 是否应该显示提醒tips（异步方法，检查关闭状态）
  Future<bool> shouldShowTip() async {
    if (!hasBadge) {
      return false;
    }
    // 检查是否今天已经关闭过提醒
    return !(await _isTipClosedToday());
  }

  /// 检查是否有可用卡券
  bool _hasAvailableCoupons() {
    // 检查体验金、赠金
    bool hasCoupons = false;
    if (availableCoupons.isNotEmpty) {
      hasCoupons = availableCoupons.any((coupon) {
        final status = coupon.userCouponStatus;
        final type = coupon.couponType;
        // 只检查待激活和待使用的卡券
        return (status == MSXCouponCenterCouponStatus.init ||
                status == MSXCouponCenterCouponStatus.active) &&
            (type == MSXCouponCenterType.futureExperience ||
                coupon.contractScope == MSXCouponContractScope.crypto);
      });
    }
    if (!hasCoupons && badgeData.value?.hasBadge == true) {
      hasCoupons = true;
    }
    // 检查抵扣金（通过合约余额）
    return hasCoupons || hasCouponBalance.value;
  }

  /// 获取提示文本
  String? getTipText(BuildContext context) {
    if (!_hasAvailableCoupons()) {
      return null;
    }

    bool hasExperience = false;
    bool hasBonus = false;

    for (var coupon in availableCoupons) {
      final status = coupon.userCouponStatus;
      if (status != MSXCouponCenterCouponStatus.init &&
          status != MSXCouponCenterCouponStatus.active) {
        continue;
      }

      final type = coupon.couponType;
      if (coupon.contractScope == MSXCouponContractScope.crypto) {
        hasExperience = true;
      } else if (type == MSXCouponCenterType.futureExperience) {
        hasBonus = true;
      }
    }

    if (hasBonus) {
      return context.l10n().home_futures_bubble_tips2;
    } else if (hasExperience) {
      return context.l10n().home_futures_bubble_tips1;
    } else if (hasCouponBalance.value) {
      return context.l10n().home_futures_bubble_tips3;
    }

    final badge = badgeData.value;
    if (badge != null && badge.hasBadge) {
      final type = badge.couponType;
      if (type == MSXCouponCenterType.futureBonus) {
        return context.l10n().home_futures_bubble_tips1;
      } else if (type == MSXCouponCenterType.futureExperience) {
        return context.l10n().home_futures_bubble_tips2;
      }
    }

    return null;
  }

  /// 获取操作按钮文本
  String? getActionText(BuildContext context) {
    if (!_hasAvailableCoupons()) {
      return null;
    }

    bool hasExperience = false;
    bool hasBonus = false;

    for (var coupon in availableCoupons) {
      final status = coupon.userCouponStatus;
      if (status != MSXCouponCenterCouponStatus.init &&
          status != MSXCouponCenterCouponStatus.active) {
        continue;
      }

      final type = coupon.couponType;
      if (coupon.contractScope == MSXCouponContractScope.crypto) {
        hasExperience = true;
      } else if (type == MSXCouponCenterType.futureExperience) {
        hasBonus = true;
      }
    }

    if (hasBonus) {
      return context.l10n().coupon_center_to_use;
    } else if (hasExperience) {
      return context.l10n().go_redeem;
    } else if (hasCouponBalance.value) {
      return context.l10n().coupon_center_to_use;
    }

    final badge = badgeData.value;
    if (badge != null && badge.hasBadge) {
      final type = badge.couponType;
      if (type == MSXCouponCenterType.futureBonus) {
        return context.l10n().go_redeem;
      } else if (type == MSXCouponCenterType.futureExperience) {
        return context.l10n().coupon_center_to_use;
      }
    }

    return null;
  }

  /// 获取气泡图标类型
  bool get shouldUseTrialIcon {
    if (!_hasAvailableCoupons()) {
      return false;
    }

    // 检查是否有体验金（futureBonus）
    bool hasExperience = false;
    bool hasBonus = false;

    for (var coupon in availableCoupons) {
      final status = coupon.userCouponStatus;
      if (status != MSXCouponCenterCouponStatus.init &&
          status != MSXCouponCenterCouponStatus.active) {
        continue;
      }

      final type = coupon.couponType;
      if (coupon.contractScope == MSXCouponContractScope.crypto) {
        hasExperience = true;
      } else if (type == MSXCouponCenterType.futureExperience) {
        // futureExperience 是赠金
        hasBonus = true;
      }
    }

    // 如果有体验金，使用体验金图标
    if (hasExperience) {
      return true;
    }

    // 如果有赠金或抵扣金，使用赠金/抵扣金图标
    if (hasBonus || hasCouponBalance.value) {
      return false;
    }

    // 检查 badgeData
    final badge = badgeData.value;
    if (badge != null && badge.hasBadge) {
      final type = badge.couponType;
      if (type == MSXCouponCenterType.futureBonus) {
        // futureBonus 是体验金
        return true;
      } else if (type == MSXCouponCenterType.futureExperience) {
        // futureExperience 是赠金
        return false;
      }
    }

    // 默认使用赠金/抵扣金图标
    return false;
  }

  /// 是否有体验金或赠金（用于自动切换tab）
  bool get hasExperienceOrBonus {
    if (!MSXUserInfoManager().isLogin()) {
      return false;
    }
    return availableCoupons.any((coupon) {
      final status = coupon.userCouponStatus;
      final type = coupon.couponType;
      return (status == MSXCouponCenterCouponStatus.init ||
              status == MSXCouponCenterCouponStatus.active) &&
          (type == MSXCouponCenterType.futureExperience ||
              coupon.contractScope == MSXCouponContractScope.crypto);
    });
  }

  void _clearAccountData() {
    badgeData.value = null;
    availableCoupons.clear();
    hasCouponBalance.value = false;
    shouldShowTipRx.value = false;
  }

  /// 获取角标提醒数据。
  Future<MSXFutureCouponBadgeModel?> fetchBadgeData() async {
    final version = ++_refreshVersion;
    final session = _currentSession;
    if (session == null || session != _badgeSession) {
      _clearAccountData();
      _badgeSession = session;
    }
    if (session == null) {
      isLoading.value = false;
      return null;
    }

    bool isCurrent() =>
        version == _refreshVersion && session == _currentSession;
    isLoading.value = true;
    try {
      final coupons = await _fetchAvailableCoupons(isCurrent);
      if (!isCurrent()) return null;
      final hasBalance = await _fetchCouponBalance();
      if (!isCurrent()) return null;

      availableCoupons.value = coupons;
      hasCouponBalance.value = hasBalance;
      final showTip = await shouldShowTip();
      if (isCurrent()) shouldShowTipRx.value = showTip;
      return null;
    } finally {
      if (version == _refreshVersion) {
        if (!isCurrent()) _clearAccountData();
        isLoading.value = false;
      }
    }
  }

  Future<List<MSXCouponCenterCouponModel>> _fetchAvailableCoupons(
    bool Function() isCurrent,
  ) async {
    try {
      final coupons = <MSXCouponCenterCouponModel>[];
      for (final status in [
        MSXCouponCenterCouponStatus.active,
        MSXCouponCenterCouponStatus.init,
      ]) {
        // 币币合约提醒只使用该市场的体验金。赠金从未限定市场的列表中筛出。
        if (!isCurrent()) return [];
        final trialFunds = await _repository.welfareUserCoupon(
          status: status,
          contractScope: MSXCouponContractScope.crypto,
          limit: 100,
        );
        coupons.addAll(trialFunds?.items
                ?.whereType<MSXCouponCenterCouponModel>()
                .where((coupon) =>
                    coupon.contractScope == MSXCouponContractScope.crypto) ??
            []);

        String? cursor;
        final seenCursors = <String>{};
        do {
          if (!isCurrent()) return [];
          final result = await _repository.welfareUserCoupon(
            status: status,
            id: cursor,
            limit: 100,
          );
          final page = result?.items ?? [];
          final grants = page.whereType<MSXCouponCenterCouponModel>().where(
              (coupon) =>
                  coupon.couponType == MSXCouponCenterType.futureExperience);
          if (grants.isNotEmpty) {
            coupons.addAll(grants);
            break;
          }
          final nextId =
              page.isEmpty ? null : page.last?.couponDistributeRecordId;
          cursor = result?.hasNext == true &&
                  nextId != null &&
                  nextId.isNotEmpty &&
                  seenCursors.add(nextId)
              ? nextId
              : null;
        } while (cursor != null);
      }
      return coupons;
    } catch (error) {
      logger.w('福利卡券请求失败: ${error.runtimeType}');
      return [];
    }
  }

  Future<bool> _fetchCouponBalance() async {
    try {
      final balances = await _loadCouponBalances();
      return balances.any(
        (value) => (Decimal.tryParse(value) ?? Decimal.zero) > Decimal.zero,
      );
    } catch (error) {
      logger.w('福利抵扣金请求失败: ${error.runtimeType}');
      return false;
    }
  }

  /// 检查提醒tips今天是否已关闭
  Future<bool> _isTipClosedToday() async {
    try {
      final closedDateStr = await _readTipClosedDate();

      // 获取当前UTC日期
      final now = DateTime.now().toUtc();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // 如果关闭日期是今天，则返回true
      return closedDateStr == todayStr;
    } catch (error) {
      logger.w('读取福利提醒关闭日期失败: ${error.runtimeType}');
      return false;
    }
  }

  /// 标记提醒tips已关闭（今天）
  Future<void> markTipClosed() async {
    try {
      final now = DateTime.now().toUtc();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final saved = await _writeTipClosedDate(todayStr);
      if (!saved) logger.w('福利提醒关闭日期未写入存储');
      shouldShowTipRx.value = false;
      // 气泡消失后，清除角标数据，个人中心红点也会消失
      clearBadge();
    } catch (error) {
      logger.w('保存福利提醒关闭日期失败: ${error.runtimeType}');
    }
  }

  /// 刷新角标数据
  Future<void> refresh() async {
    await fetchBadgeData();
  }

  void clearBadge() {
    badgeData.value = null;
  }

  /// 检查指定交易对是否有角标提醒
  bool hasBadgeForSymbol(String symbol) {
    final data = badgeData.value;
    if (data == null || !data.hasBadge) {
      return false;
    }
    final symbols = data.symbols;
    if (symbols == null || symbols.isEmpty) {
      return true;
    }
    return symbols.contains(symbol.toLowerCase());
  }

  /// 获取角标数据
  // Future<MSXFutureCouponBadgeModel?> getBadgeData({bool forceRefresh = false}) async {
  //   if (forceRefresh || badgeData.value == null) {
  //     return await fetchBadgeData();
  //   }
  //   return badgeData.value;
  // }
}
