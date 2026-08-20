
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_widgets/msx_alert.dart';

import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_add_balance_dialog.dart';

// 补充 USDT
void addBalanceDialog(BuildContext context, {
  required String currency
}) {
  showFinanceAddBalanceDialog(
      context,
      context.l10n().supplement.format([currency]),
      currency.toLowerCase(),
      bizType: "SPOT",
  );
}

// 可用余额
void accountTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().spot_account_tips,
      positiveText: context.l10n().i_know
  );
}

// 剩余可投
void surplusTnvestmentTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().surplus_investment_tips,
      positiveText: context.l10n().i_know
  );
}

// 参考年化
void referenceAnnualizationTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().reference_annualization_tips,
      positiveText: context.l10n().i_know
  );
}

// 每日最小收益
void dailyMinimumRevenueTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().daily_minimum_revenue_tips,
      positiveText: context.l10n().i_know
  );
}

// 每日派息
void dailyDividendDistributionTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().daily_dividend_distribution_tips,
      positiveText: context.l10n().i_know
  );
}

// SMH每日派息
void smhDailyDividendDistributionTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().smh_daily_dividend_distribution_tips,
      positiveText: context.l10n().i_know
  );
}

// 每日收益
void dailyRevenueTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().daily_revenue_tips,
      positiveText: context.l10n().i_know
  );
}

/// 支付金额
void paymentAmountTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().payment_amount_tips,
      positiveText: context.l10n().i_know
  );
}

// 申购该产品需要质押JC，质押比例为50%，质押数量=申购份额*质押比例
// 质押数量在产品到期后会返还到您的现货账户
void stakingTips(BuildContext context, {
  required String stakingCurrency,
  required String stakingPercent
}) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().staking_tips.format([stakingCurrency, stakingPercent]),
      positiveText: context.l10n().i_know
  );
}

void aaaaaaaaaaaa(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().futures_coupon_tips,
      positiveText: context.l10n().i_know
  );
}

// 系统维护中，请稍后再试
void systemMaintainTips(BuildContext context) {
  showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().system_maintain_tips,
      positiveText: context.l10n().i_know
  );
}