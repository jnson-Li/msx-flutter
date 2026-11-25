import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 卡券类型
enum MSXWelfareCenterCouponType {
  /// 合约赠金
  futureExperience('FUTURE_EXPERIENCE'),

  /// 合约体验金
  futureBonus('FUTURE_BONUS'),

  /// 合约抵扣金
  deduction('DEDUCTION');

  final String value;

  const MSXWelfareCenterCouponType(this.value);

  static MSXWelfareCenterCouponType? fromString(dynamic value) =>
      MSXWelfareCenterCouponType.values
          .firstOrNullWhere(
            (element) => element.value == value,
          );

  String name(BuildContext context) {
    switch (this) {
      case MSXWelfareCenterCouponType.futureExperience:
        return context.l10n().futures_bonus;
      case MSXWelfareCenterCouponType.futureBonus:
        return context.l10n().futures_trial_fund;
      case MSXWelfareCenterCouponType.deduction:
        return context.l10n().futures_deduction;
    }
  }
}

/// 卡券状态
enum MSXWelfareCenterCouponStatus {
  /// 可使用
  active('ACTIVE'),

  /// 过期
  expire('EXPIRE'),

  /// 禁用
  forbidden('FORBIDDEN'),

  /// 待激活
  init('INIT'),

  /// 已使用
  used('USED');

  final String value;

  const MSXWelfareCenterCouponStatus(this.value);

  static MSXWelfareCenterCouponStatus? fromString(dynamic value) =>
      MSXWelfareCenterCouponStatus.values
          .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXWelfareCenterCouponStatus.init:
        return context.l10n().welfare_center_coupon_status_init;
      case MSXWelfareCenterCouponStatus.active:
        return context.l10n().welfare_center_coupon_status_active;
      case MSXWelfareCenterCouponStatus.used:
        return context.l10n().welfare_center_coupon_status_used;
      case MSXWelfareCenterCouponStatus.expire:
      case MSXWelfareCenterCouponStatus.forbidden:
        return context.l10n().welfare_center_coupon_status_expire;
    }
  }
}

/// 任务类型
enum MSXWelfareCenterTaskType {
  depositMoney('DEPOSIT_MONEY'),
  futures('FUTURES'),
  invite('INVITE'),
  jc('JC');

  final String value;

  const MSXWelfareCenterTaskType(this.value);

  static MSXWelfareCenterTaskType? fromString(dynamic value) =>
      MSXWelfareCenterTaskType.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 任务状态
enum MSXWelfareCenterTaskStatus {
  completed('COMPLETED'),
  expired('EXPIRED'),
  forbidden('FORBIDDEN'),
  received('RECEIVED');

  final String value;

  const MSXWelfareCenterTaskStatus(this.value);

  static MSXWelfareCenterTaskStatus? fromString(dynamic value) =>
      MSXWelfareCenterTaskStatus.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 任务项类型
enum MSXWelfareCenterTaskItemType {
  // 入金
  /// 累计充值净资产
  depositTotalNetAssets('DEPOSIT_TOTAL_NET_ASSETS'),

  // 合约
  /// 合约N天内交易量
  futuresNDayTradeVolume('FUTURES_N_DAY_TRADE_VOLUME'),

  /// 合约首次交易量
  futuresFirstTradeVolume('FUTURES_FIRST_TRADE_VOLUME'),

  /// 首笔划转到合约的资产
  futuresFirstTransferInAssets('FUTURES_FIRST_TRANSFER_IN_ASSETS'),

  /// 累计划转到合约的资产
  futuresTransferInTotalAssets('FUTURES_TRANSFER_IN_TOTAL_ASSETS'),

  // KYC 认证
  /// 初级认证
  kycPrimaryCertification('KYC_PRIMARY_CERTIFICATION'),

  /// 高级认证
  kycAdvancedCertification('KYC_ADVANCED_CERTIFICATION'),

  /// 企业认证
  kycEnterpriseCertification('KYC_ENTERPRISE_CERTIFICATION'),

  /// 无门槛
  thresholdFree('THRESHOLD_FREE');

  final String value;

  const MSXWelfareCenterTaskItemType(this.value);

  static MSXWelfareCenterTaskItemType? fromString(dynamic value) =>
      MSXWelfareCenterTaskItemType.values
          .firstOrNullWhere((element) => element.value == value);
}
