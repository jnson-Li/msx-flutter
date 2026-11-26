import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 卡券响应中的券种。
enum MSXCouponCenterType {
  futureExperience('FUTURE_EXPERIENCE'),
  futureBonus('FUTURE_BONUS'),
  deduction('DEDUCTION');

  const MSXCouponCenterType(this.value);

  final String value;

  static MSXCouponCenterType? fromString(dynamic value) =>
      values.firstOrNullWhere((type) => type.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXCouponCenterType.futureExperience:
        return context.l10n().futures_bonus;
      case MSXCouponCenterType.deduction:
        return context.l10n().futures_deduction;
      case MSXCouponCenterType.futureBonus:
        return context.l10n().futures_crypto_trial_fund;
    }
  }
}

/// 体验金适用的合约市场，也是卡券接口的筛选值。
enum MSXCouponContractScope {
  crypto('CRYPTO'),
  rwa('RWA');

  const MSXCouponContractScope(this.value);

  final String value;

  static MSXCouponContractScope? fromString(dynamic value) =>
      values.firstOrNullWhere((scope) => scope.value == value);

  static MSXCouponContractScope forMarket(MSXKlineMarketType market) =>
      market == MSXKlineMarketType.rwaFutures ? rwa : crypto;

  String label(BuildContext context) => this == rwa
      ? context.l10n().futures_rwa_trial_fund
      : context.l10n().futures_crypto_trial_fund;
}

/// 卡券状态
enum MSXCouponCenterCouponStatus {
  /// 待兑换
  active('ACTIVE'),

  /// 过期
  expire('EXPIRE'),

  /// 禁用
  forbidden('FORBIDDEN'),

  /// 待激活
  init('INIT'),

  /// 待使用：已兑换成功，等待前往交易使用
  using('USING'),

  /// 已使用
  used('USED');

  final String value;

  const MSXCouponCenterCouponStatus(this.value);

  static MSXCouponCenterCouponStatus? fromString(dynamic value) =>
      MSXCouponCenterCouponStatus.values
          .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXCouponCenterCouponStatus.init:
        return context.l10n().coupon_center_coupon_status_init;
      case MSXCouponCenterCouponStatus.active:
        return context.l10n().coupon_center_coupon_status_pending_redeem;
      case MSXCouponCenterCouponStatus.using:
        return context.l10n().coupon_center_coupon_status_active;
      case MSXCouponCenterCouponStatus.used:
        return context.l10n().coupon_center_coupon_status_used;
      case MSXCouponCenterCouponStatus.expire:
      case MSXCouponCenterCouponStatus.forbidden:
        return context.l10n().coupon_center_coupon_status_expire;
    }
  }
}

/// 任务类型
enum MSXCouponCenterTaskType {
  depositMoney('DEPOSIT_MONEY'),
  futures('FUTURES'),
  invite('INVITE'),
  jc('JC');

  final String value;

  const MSXCouponCenterTaskType(this.value);

  static MSXCouponCenterTaskType? fromString(dynamic value) =>
      MSXCouponCenterTaskType.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 任务状态
enum MSXCouponCenterTaskStatus {
  completed('COMPLETED'),
  expired('EXPIRED'),
  forbidden('FORBIDDEN'),
  received('RECEIVED');

  final String value;

  const MSXCouponCenterTaskStatus(this.value);

  static MSXCouponCenterTaskStatus? fromString(dynamic value) =>
      MSXCouponCenterTaskStatus.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 任务项类型
enum MSXCouponCenterTaskItemType {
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

  const MSXCouponCenterTaskItemType(this.value);

  static MSXCouponCenterTaskItemType? fromString(dynamic value) =>
      MSXCouponCenterTaskItemType.values
          .firstOrNullWhere((element) => element.value == value);
}
