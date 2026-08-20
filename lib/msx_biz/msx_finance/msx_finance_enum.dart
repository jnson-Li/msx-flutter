import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';

/// 产品状态
// enum MSXFinanceProductStatus {
//   CLOSED, // 已结束
//   MINING, // 挖矿中
//   NONE, // 无状态
//   ONGOING, // 运行中
//   PENDING, // 待运行
//   PRE_SUBSCRIBING, // 预申购
//   SUBSCRIBING, // 申购中
//   WARMING, // 预热中
//   ;
//
//   static MSXFinanceProductStatus? fromString(dynamic value) =>
//       MSXFinanceProductStatus.values
//           .firstOrNullWhere((element) => element.name == value);
// }

enum MSXFinanceOrder {
  ///> SUBSCRIBE（申购）,
  ///> REDEEM（赎回）,
  ///> SETTLE_INTEREST（结息）,
  ///> REINVEST_INTEREST（复投）,
  ///> REINVEST (续投),
  ///> STAKE（质押）,
  ///> UN_STAKE（解押）
  REDEEM("REDEEM"),
  SUBSCRIBE("SUBSCRIBE"),
  REINVEST_INTEREST("REINVEST_INTEREST"),
  REINVEST("REINVEST"),
  SETTLE_INTEREST("SETTLE_INTEREST"),
  STAKE("STAKE"),
  UN_STAKE("UN_STAKE"),
  ;

  final String value;

  const MSXFinanceOrder(this.value);

  String getName(BuildContext context) {
    switch (this) {
      case MSXFinanceOrder.REDEEM:
        return context.l10n().finance_redeem;
      case MSXFinanceOrder.REINVEST_INTEREST:
        return "${context.l10n().finance_interest}(${context.l10n().finance_reinvest_interest})";
      case MSXFinanceOrder.REINVEST:
        return context.l10n().finance_reinvest;
      case MSXFinanceOrder.STAKE:
        return context.l10n().finance_stake;
      case MSXFinanceOrder.SUBSCRIBE:
        return context.l10n().finance_subscribe;
      case MSXFinanceOrder.UN_STAKE:
        return context.l10n().finance_un_stake;
      case MSXFinanceOrder.SETTLE_INTEREST:
        return "${context.l10n().finance_interest}(${context.l10n().finance_pai_fa})";
    }
  }

  static MSXFinanceOrder? fromString(dynamic value) =>
      MSXFinanceOrder.values.firstOrNullWhere((element) => element.value == value);
}

enum MSXFinancePositionStatus {
  COMPLETE("COMPLETE"),
  PARTIALLY_REDEEMING("PARTIALLY_REDEEMING"),
  REDEEMING("REDEEMING"),
  RUNNING("RUNNING"),
  START_PENDING("START_PENDING");

  final String value;

  const MSXFinancePositionStatus(this.value);

  // POS质押 新币挖矿 云算力
  String getName(BuildContext context, {MSXJCFinanceProductType? productType}) {
    switch (this) {
      case MSXFinancePositionStatus.COMPLETE:
        return context.l10n().finish;
      case MSXFinancePositionStatus.PARTIALLY_REDEEMING:
        return context.l10n().partially_redeem;
      case MSXFinancePositionStatus.REDEEMING:
        return context.l10n().redeeming;
      case MSXFinancePositionStatus.RUNNING:
        if (productType == MSXJCFinanceProductType.POS_STAKING ||
          productType == MSXJCFinanceProductType.HASH_RATE ||
          productType == MSXJCFinanceProductType.LAUNCH_POOL) {
          return context.l10n().mining;
        }
        return context.l10n().ongoing;
      case MSXFinancePositionStatus.START_PENDING:
        return context.l10n().pending;
    }
  }

  static MSXFinancePositionStatus? fromString(dynamic value) =>
      MSXFinancePositionStatus.values
          .firstOrNullWhere((element) => element.value == value);
}

enum MSXFinanceOrderStatus {
  ///> SUCCESS（成功）,
  ///> PENDING（等待）,
  ///> FAIL （失败）
  FAIL("FAIL"),
  PENDING("PENDING"),
  SUCCESS("SUCCESS"),
  ;

  final String value;

  const MSXFinanceOrderStatus(this.value);

  String getName(BuildContext context) {
    switch (this) {
      case MSXFinanceOrderStatus.FAIL:
        return context.l10n().failed;
      case MSXFinanceOrderStatus.SUCCESS:
        return context.l10n().success;
      case MSXFinanceOrderStatus.PENDING:
        return context.l10n().finance_state_pending;
    }
  }

  static MSXFinanceOrderStatus? fromString(dynamic value) =>
      MSXFinanceOrderStatus.values
          .firstOrNullWhere((element) => element.value == value);
}
