import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:get/get.dart';


/// 合约角标提醒数据管理服务
class MSXFutureCouponBadgeService extends GetxService {
  static MSXFutureCouponBadgeService get instance => Get.find<MSXFutureCouponBadgeService>();

  final MSXWelfareCenterRepository _repository = MSXWelfareCenterRepository();

  /// 角标提醒数据
  final Rx<MSXFutureCouponBadgeModel?> badgeData = Rx<MSXFutureCouponBadgeModel?>(null);

  /// 可用卡券列表
  final RxList<MSXWelfareCenterCouponModel> availableCoupons = <MSXWelfareCenterCouponModel>[].obs;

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
        return (status == MSXWelfareCenterCouponStatus.init ||
                status == MSXWelfareCenterCouponStatus.active) &&
            (type == MSXWelfareCenterCouponType.futureExperience ||
                type == MSXWelfareCenterCouponType.futureBonus);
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
      if (status != MSXWelfareCenterCouponStatus.init &&
          status != MSXWelfareCenterCouponStatus.active) {
        continue;
      }

      final type = coupon.couponType;
      if (type == MSXWelfareCenterCouponType.futureBonus) {
        hasExperience = true;
      } else if (type == MSXWelfareCenterCouponType.futureExperience) {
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
      if (type == MSXWelfareCenterCouponType.futureBonus) {
        return context.l10n().home_futures_bubble_tips1;
      } else if (type == MSXWelfareCenterCouponType.futureExperience) {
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
      if (status != MSXWelfareCenterCouponStatus.init &&
          status != MSXWelfareCenterCouponStatus.active) {
        continue;
      }

      final type = coupon.couponType;
      if (type == MSXWelfareCenterCouponType.futureBonus) {
        hasExperience = true;
      } else if (type == MSXWelfareCenterCouponType.futureExperience) {
        hasBonus = true;
      }
    }

    if (hasBonus) {
      return context.l10n().welfare_center_to_use;
    } else if (hasExperience) {
      return context.l10n().go_redeem;
    } else if (hasCouponBalance.value) {
      return context.l10n().welfare_center_to_use;
    }

    final badge = badgeData.value;
    if (badge != null && badge.hasBadge) {
      final type = badge.couponType;
      if (type == MSXWelfareCenterCouponType.futureBonus) {
        return context.l10n().go_redeem;
      } else if (type == MSXWelfareCenterCouponType.futureExperience) {
        return context.l10n().welfare_center_to_use;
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
      if (status != MSXWelfareCenterCouponStatus.init &&
          status != MSXWelfareCenterCouponStatus.active) {
        continue;
      }

      final type = coupon.couponType;
      if (type == MSXWelfareCenterCouponType.futureBonus) {
        // futureBonus 是体验金
        hasExperience = true;
      } else if (type == MSXWelfareCenterCouponType.futureExperience) {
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
      if (type == MSXWelfareCenterCouponType.futureBonus) {
        // futureBonus 是体验金
        return true;
      } else if (type == MSXWelfareCenterCouponType.futureExperience) {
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
      return (status == MSXWelfareCenterCouponStatus.init ||
              status == MSXWelfareCenterCouponStatus.active) &&
          (type == MSXWelfareCenterCouponType.futureExperience ||
              type == MSXWelfareCenterCouponType.futureBonus);
    });
  }

  /// 获取角标提醒数据
  Future<MSXFutureCouponBadgeModel?> fetchBadgeData() async {
    if (!MSXUserInfoManager().isLogin()) {
      badgeData.value = null;
      availableCoupons.clear();
      hasCouponBalance.value = false;
      shouldShowTipRx.value = false;
      isLoading.value = false;
      return null;
    }
    
    isLoading.value = true;
    try {
      
      // 同时获取可用卡券列表
      await _fetchAvailableCoupons();
      // 获取抵扣金信息
      await _fetchCouponBalance();
      // 更新是否应该显示提醒tips
      await _updateShouldShowTip();
      
      // return result;
      return null;
    } catch (e) {
      badgeData.value = null;
      availableCoupons.clear();
      shouldShowTipRx.value = false;
      return null;
    } finally {
      isLoading.value = false;
    }
  }

  /// 获取可用卡券列表
  Future<void> _fetchAvailableCoupons() async {
    if (!MSXUserInfoManager().isLogin()) {
      availableCoupons.clear();
      shouldShowTipRx.value = false;
      return;
    }

    try {
      // 获取所有可用的合约卡券（体验金和赠金）
      final experienceCoupons = await _repository.welfareUserCoupon(
        status: MSXWelfareCenterCouponStatus.active,
        type: MSXWelfareCenterCouponType.futureExperience,
        limit: 100,
      );
      
      final bonusCoupons = await _repository.welfareUserCoupon(
        status: MSXWelfareCenterCouponStatus.active,
        type: MSXWelfareCenterCouponType.futureBonus,
        limit: 100,
      );

      // 合并卡券列表
      final allCoupons = <MSXWelfareCenterCouponModel>[];
      if (experienceCoupons?.items != null) {
        allCoupons.addAll(
          experienceCoupons!.items!.whereType<MSXWelfareCenterCouponModel>(),
        );
      }
      if (bonusCoupons?.items != null) {
        allCoupons.addAll(
          bonusCoupons!.items!.whereType<MSXWelfareCenterCouponModel>(),
        );
      }

      // 同时获取待激活的卡券
      final initExperienceCoupons = await _repository.welfareUserCoupon(
        status: MSXWelfareCenterCouponStatus.init,
        type: MSXWelfareCenterCouponType.futureExperience,
        limit: 100,
      );
      
      final initBonusCoupons = await _repository.welfareUserCoupon(
        status: MSXWelfareCenterCouponStatus.init,
        type: MSXWelfareCenterCouponType.futureBonus,
        limit: 100,
      );

      if (initExperienceCoupons?.items != null) {
        allCoupons.addAll(
          initExperienceCoupons!.items!.whereType<MSXWelfareCenterCouponModel>(),
        );
      }
      if (initBonusCoupons?.items != null) {
        allCoupons.addAll(
          initBonusCoupons!.items!.whereType<MSXWelfareCenterCouponModel>(),
        );
      }

      availableCoupons.value = allCoupons;
    } catch (e) {
      // 获取失败时清空列表
      availableCoupons.clear();
    }
  }

  /// 获取抵扣金信息（通过合约余额接口）
  Future<void> _fetchCouponBalance() async {
    if (!MSXUserInfoManager().isLogin()) {
      hasCouponBalance.value = false;
      return;
    }

    try {
      final repository = MSXFuturesRepository(type: MSXKlineMarketType.uType);
      final balanceList = await repository.allBanlanceList();
      
      // 检查是否有抵扣金（coupon字段大于0）
      bool hasCoupon = false;
      for (var balance in balanceList) {
        final coupon = balance.coupon;
        if (coupon.isNotEmpty) {
          try {
            final couponValue = double.tryParse(coupon) ?? 0;
            if (couponValue > 0) {
              hasCoupon = true;
              break;
            }
          } catch (e) {
            // 解析失败，跳过
          }
        }
      }
      
      hasCouponBalance.value = hasCoupon;
    } catch (e) {
      hasCouponBalance.value = false;
    }
  }

  /// 检查提醒tips今天是否已关闭
  Future<bool> _isTipClosedToday() async {
    try {
      final closedDateStr = MSXMMKVUtil.getStringAsync(_keyTipClosedDate);

      // 获取当前UTC日期
      final now = DateTime.now().toUtc();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // 如果关闭日期是今天，则返回true
      return closedDateStr == todayStr;
    } catch (e) {
      return false;
    }
  }

  /// 更新是否应该显示提醒tips
  Future<void> _updateShouldShowTip() async {
    if (!hasBadge) {
      shouldShowTipRx.value = false;
      return;
    }
    final isClosed = await _isTipClosedToday();
    shouldShowTipRx.value = !isClosed;
  }

  /// 标记提醒tips已关闭（今天）
  Future<void> markTipClosed() async {
    try {
      final now = DateTime.now().toUtc();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      await MSXMMKVUtil.setString(_keyTipClosedDate, todayStr);
      shouldShowTipRx.value = false;
      // 气泡消失后，清除角标数据，个人中心红点也会消失
      clearBadge();
    } catch (e) {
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

