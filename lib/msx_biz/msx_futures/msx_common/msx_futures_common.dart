import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXJCOrderState {
  NOT_TRIGGERED("NOT_TRIGGERED"), // 未触发
  TRIGGERING("TRIGGERING"), // 触发中
  TRIGGERED("TRIGGERED"), // 已触发
  PARTIALLY_CANCELED("PARTIALLY_CANCELED"), // 部分撤销-部分成交
  USER_REVOCATION("USER_REVOCATION"), // 用户撤销-已撤销
  PLATFORM_REVOCATION("PLATFORM_REVOCATION"), // 拒绝-已撤销
  NEW("NEW"), // 新建订单-未成交
  PARTIALLY_FILLED("PARTIALLY_FILLED"), // 部分成交
  FILLED("FILLED"), // 全部成交
  CANCELED("CANCELED"), // 用户撤销-已撤销
  REJECTED("REJECTED"), // 下单失败
  EXPIRED("EXPIRED"), // 已过期
  UNFINISHED("UNFINISHED"), // 未完成-未成交
  HISTORY("HISTORY"), // 历史-未成交
  DELEGATION_FAILED("DELEGATION_FAILED"); // 委托失败-已撤销

  const MSXJCOrderState(this.value);

  final String value;

  static MSXJCOrderState fromValue(dynamic value) =>
      MSXJCOrderState.values
          .firstOrNullWhere((element) => element.value == value) ??
      MSXJCOrderState.UNFINISHED;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCOrderState.NOT_TRIGGERED:
        return context.l10n().not_triggered; // 未触发
      case MSXJCOrderState.TRIGGERING:
        return context.l10n().triggering; // 触发中
      case MSXJCOrderState.TRIGGERED:
        return context.l10n().triggered; // 已触发
      case MSXJCOrderState.PARTIALLY_CANCELED:
        return context.l10n().partially_traded; // 部分撤销 - 部分成交
      case MSXJCOrderState.USER_REVOCATION:
        return context.l10n().spot_canceled; // 用户撤销-已撤销
      case MSXJCOrderState.PLATFORM_REVOCATION:
        return context.l10n().spot_canceled; // 拒绝-已撤销
      case MSXJCOrderState.NEW:
        return context.l10n().not_traded; // 新建订单-未成交
      case MSXJCOrderState.PARTIALLY_FILLED:
        return context.l10n().partially_traded; // 部分成交
      case MSXJCOrderState.FILLED:
        return context.l10n().filled; // 全部成交
      case MSXJCOrderState.CANCELED:
        return context.l10n().spot_canceled; // 用户撤销-已撤销
      case MSXJCOrderState.REJECTED:
        return context.l10n().jc_order_failed; // 下单失败
      case MSXJCOrderState.EXPIRED:
        return context.l10n().welfare_center_coupon_status_expire; // 已过期
      case MSXJCOrderState.UNFINISHED:
        return context.l10n().not_traded; // 未完成-未成交
      case MSXJCOrderState.HISTORY:
        return context.l10n().not_traded; // 历史-未成交
      case MSXJCOrderState.DELEGATION_FAILED:
        return context.l10n().spot_canceled; // 委托失败-已撤销 futures_entrust_failed
    }
  }

  Color titleColor(BuildContext context) {
    switch (this) {
      case MSXJCOrderState.NOT_TRIGGERED:
        return context.cvColors().red; // 未触发
      case MSXJCOrderState.TRIGGERING:
        return context.cvColors().green; // 触发中
      case MSXJCOrderState.TRIGGERED:
        return context.cvColors().green; // 已触发
      case MSXJCOrderState.PARTIALLY_CANCELED:
        return context.cvColors().main; // 部分撤销-部分成交
      case MSXJCOrderState.USER_REVOCATION:
        return context.cvColors().textDisable; // 用户撤销-已撤销
      case MSXJCOrderState.PLATFORM_REVOCATION:
        return context.cvColors().textDisable; // 拒绝-未成交
      case MSXJCOrderState.NEW:
        return context.cvColors().red; // 新建订单-未成交
      case MSXJCOrderState.PARTIALLY_FILLED:
        return context.cvColors().main; // 部分成交
      case MSXJCOrderState.FILLED:
        return context.cvColors().green; // 全部成交
      case MSXJCOrderState.CANCELED:
        return context.cvColors().textDisable; // 用户撤销-已撤销
      case MSXJCOrderState.REJECTED:
        return context.cvColors().red; // 下单失败
      case MSXJCOrderState.EXPIRED:
        return context.cvColors().red; // 已过期
      case MSXJCOrderState.UNFINISHED:
        return context.cvColors().red; // 未完成-未成交
      case MSXJCOrderState.HISTORY:
        return context.cvColors().red; // 历史-未成交
      case MSXJCOrderState.DELEGATION_FAILED:
        return context.cvColors().textDisable; // 委托失败
    }
  }

  Color bgColor(BuildContext context) {
    switch (this) {
      case MSXJCOrderState.NOT_TRIGGERED:
        return context.cvColors().redA10; // 未触发
      case MSXJCOrderState.TRIGGERING:
        return context.cvColors().greenA10; // 触发中
      case MSXJCOrderState.TRIGGERED:
        return context.cvColors().greenA10; // 已触发
      case MSXJCOrderState.PARTIALLY_CANCELED:
        return context.cvColors().mainA10; // 部分撤销-部分成交
      case MSXJCOrderState.USER_REVOCATION:
        return context.cvColors().inputBackground; // 用户撤销-已撤销
      case MSXJCOrderState.PLATFORM_REVOCATION:
        return context.cvColors().inputBackground; // 拒绝-未成交
      case MSXJCOrderState.NEW:
        return context.cvColors().redA10; // 新建订单-未成交
      case MSXJCOrderState.PARTIALLY_FILLED:
        return context.cvColors().mainA10; // 部分成交
      case MSXJCOrderState.FILLED:
        return context.cvColors().greenA10; // 全部成交
      case MSXJCOrderState.CANCELED:
        return context.cvColors().inputBackground; // 用户撤销-已撤销
      case MSXJCOrderState.REJECTED:
        return context.cvColors().redA10; // 下单失败
      case MSXJCOrderState.EXPIRED:
        return context.cvColors().redA10; // 已过期
      case MSXJCOrderState.UNFINISHED:
        return context.cvColors().redA10; // 未完成-未成交
      case MSXJCOrderState.HISTORY:
        return context.cvColors().redA10; // 历史-未成交
      case MSXJCOrderState.DELEGATION_FAILED:
        return context.cvColors().inputBackground; // 委托失败
    }
  }

  // 订单状态图标
  String iconPath() {
    switch (this) {
      case MSXJCOrderState.NEW:
      case MSXJCOrderState.NOT_TRIGGERED:
      case MSXJCOrderState.REJECTED:
      case MSXJCOrderState.EXPIRED:
      case MSXJCOrderState.UNFINISHED:
      case MSXJCOrderState.HISTORY:
        return MsximageAsset.assetSvgMsxFuturesIconOrderError;
      case MSXJCOrderState.FILLED:
      case MSXJCOrderState.TRIGGERING:
      case MSXJCOrderState.TRIGGERED:
        return MsximageAsset.assetSvgMsxFuturesIconOrderSuccess;
      default:
        return "";
    }
  }

  bool get isShowInfo {
    if (this == MSXJCOrderState.USER_REVOCATION ||
        this == MSXJCOrderState.PLATFORM_REVOCATION ||
        this == MSXJCOrderState.DELEGATION_FAILED) {
      return true;
    }
    return false;
  }
}

enum MSXJCBalanceBillsType {
  ALL(""), // 全部类型
  EXCHANGE("EXCHANGE"), // 划转
  CLOSE_POSITION("CLOSE_POSITION"), // 平仓盈亏
  TAKE_OVER("TAKE_OVER"), // 仓位接管
  QIANG_PING_MANAGER("QIANG_PING_MANAGER"), // 强平清算
  FUND("FUND"), // 资金费用
  FEE("FEE"), // 手续费
  ADL("ADL"), // 自动减仓
  MERGE("MERGE"), // 持仓合并
  BONUS_GRANT("BONUS_GRANT"), // 体验金发放
  BONUS_TAKE_BACK("BONUS_TAKE_BACK"), // 体验金回收
  REFERRAL_KICKBACK("REFERRAL_KICKBACK"), // 推荐人返佣
  COUPON_DEDUCTION("COUPON_DEDUCTION"), // 抵扣金抵扣
  AFFILIATE_KICKBACK("AFFILIATE_KICKBACK"), // 代理返佣
  CASH_BACK("CASH_BACK"), // 返现
  SYSTEM_CLOSE_POSITION("SYSTEM_CLOSE_POSITION"), // 系统平仓
  DELIVERY_FEE("DELIVERY_FEE"), // 交割费
  COPY_TRADE_FOLLOWER_PROFIT("COPY_TRADE_FOLLOWER_PROFIT"), // 跟单支出
  COPY_TRADE_FOLLOWER_PROFIT_BACK("COPY_TRADE_FOLLOWER_PROFIT_BACK"), // 分润退还
  COPY_TRADE_LEADER_PROFIT("COPY_TRADE_LEADER_PROFIT"), // 带单收入
  INVITATION_COMMISSION("INVITATION_COMMISSION"), // 邀请返佣
  INVITATION_CASHBACK("INVITATION_CASHBACK"), // 邀请返现
  BONUS_COUPON_PROFIT("BONUS_COUPON_PROFIT"), // 赠金收益
  BONUS_COUPON_GRANT("BONUS_COUPON_GRANT"), // 体验金发放
  BONUS_COUPON_RECOVERY("BONUS_COUPON_RECOVERY"); // 体验金回收

  const MSXJCBalanceBillsType(this.value);

  final String value;

  static MSXJCBalanceBillsType fromValue(dynamic value) =>
      MSXJCBalanceBillsType.values
          .firstOrNullWhere((element) => element.value == value) ??
      MSXJCBalanceBillsType.ALL;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCBalanceBillsType.ALL:
        // 全部类型
        return context.l10n().all_type;
      case MSXJCBalanceBillsType.EXCHANGE:
        // 划转
        return context.l10n().transfer;
      case MSXJCBalanceBillsType.CLOSE_POSITION:
        // 平仓盈亏
        return context.l10n().realized_pnl;
      case MSXJCBalanceBillsType.TAKE_OVER:
        // 仓位接管
        return context.l10n().position_takeover;
      case MSXJCBalanceBillsType.QIANG_PING_MANAGER:
        // 强平清算
        return context.l10n().liquidation;
      case MSXJCBalanceBillsType.FUND:
        // 资金费用
        return context.l10n().funding_fee;
      case MSXJCBalanceBillsType.FEE:
        // 手续费
        return context.l10n().fee_softnote;
      case MSXJCBalanceBillsType.ADL:
        // 自动减仓
        return context.l10n().futures_auto_deleveraging;
      case MSXJCBalanceBillsType.MERGE:
        // 持仓合并
        return context.l10n().position_consolidation;
      case MSXJCBalanceBillsType.BONUS_GRANT:
        // 体验金发放
        return context.l10n().futures_contract_grant;
      case MSXJCBalanceBillsType.BONUS_TAKE_BACK:
        // 体验金回收
        return context.l10n().futures_contract_back;
      case MSXJCBalanceBillsType.REFERRAL_KICKBACK:
        // 推荐人返佣
        return context.l10n().futures_referral_kickback;
      case MSXJCBalanceBillsType.COUPON_DEDUCTION:
        // 抵扣金抵扣
        return context.l10n().futures_coupom_deduction;
      case MSXJCBalanceBillsType.AFFILIATE_KICKBACK:
        // 代理返佣
        return context.l10n().futures_agency_commission;
      case MSXJCBalanceBillsType.CASH_BACK:
        // 返现
        return context.l10n().futures_contract_cash;
      case MSXJCBalanceBillsType.SYSTEM_CLOSE_POSITION:
        // 系统平仓
        return context.l10n().futures_system_close;
      case MSXJCBalanceBillsType.DELIVERY_FEE:
        // 交割费
        return context.l10n().futures_delivery_fee;
      case MSXJCBalanceBillsType.COPY_TRADE_FOLLOWER_PROFIT:
        // 跟单支出
        return context.l10n().futures_copy_trade_spending;
      case MSXJCBalanceBillsType.COPY_TRADE_FOLLOWER_PROFIT_BACK:
        // 分润退还
        return context.l10n().futures_copy_trade_dividend_refund;
      case MSXJCBalanceBillsType.COPY_TRADE_LEADER_PROFIT:
        // 带单收入
        return context.l10n().futures_copy_trade_income;
      case MSXJCBalanceBillsType.INVITATION_COMMISSION:
        // 邀请返佣
        return context.l10n().futures_capital_commission;
      case MSXJCBalanceBillsType.INVITATION_CASHBACK:
        // 邀请返现
        return context.l10n().futures_capital_cash;
      case MSXJCBalanceBillsType.BONUS_COUPON_PROFIT:
        // 赠金收益
        return context.l10n().future_bonus_income;
      case MSXJCBalanceBillsType.BONUS_COUPON_GRANT:
        // 体验金发放
        return context.l10n().futures_contract_grant;
      case MSXJCBalanceBillsType.BONUS_COUPON_RECOVERY:
        // 体验金回收
        return context.l10n().futures_contract_back;
    }
  }
}

enum MSXJCFuturesPageType {
  none("none"), // 未知
  position("position"), // 持仓
  orders("orders"), // 当前委托
  coupons("coupons"), // 我的卡券
  leader("leader"); // 当前跟单 - 当前带单

  final String value;

  const MSXJCFuturesPageType(this.value);

  static MSXJCFuturesPageType fromValue(dynamic value) =>
      MSXJCFuturesPageType.values
          .firstOrNullWhere((element) => element.value == value) ??
      MSXJCFuturesPageType.none;

  String title(BuildContext context, bool isLeader) {
    switch (this) {
      case MSXJCFuturesPageType.none:
        return "NONE";
      case MSXJCFuturesPageType.position:
        return context.l10n().futures_position_name;
      case MSXJCFuturesPageType.orders:
        return context.l10n().current_ordering;
      case MSXJCFuturesPageType.coupons:
        return context.l10n().futures_my_coupons;
      case MSXJCFuturesPageType.leader:
        // 当前跟单
        String following = context.l10n().futures_currently_documenting_copy;
        // 当前带单
        String leadingOrders = context.l10n().futures_currently_documenting;
        final leaderTitle = isLeader ? leadingOrders : following;
        return leaderTitle;
    }
  }

  // 默认的分组排序
  List<MSXJCFuturesPageType> get defaultSort {
    return [
      MSXJCFuturesPageType.position,
      MSXJCFuturesPageType.orders,
      MSXJCFuturesPageType.coupons,
    ];
  }
}

enum MSXJCFuturesInforsPageType {
  FundingRates(0), // 资金费率
  RiskProtectionFund(1), // 风险保障基金
  ContractIndex(2), // 合约指数
  TradingRules(3), // 交易规则
  RiskLimits(4); // 风险限额

  const MSXJCFuturesInforsPageType(this.value);

  final int value;

  static MSXJCFuturesInforsPageType fromValue(dynamic value) =>
      MSXJCFuturesInforsPageType.values
          .firstOrNullWhere((element) => element.value == value) ??
      MSXJCFuturesInforsPageType.FundingRates;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCFuturesInforsPageType.FundingRates:
        return context.l10n().flutter_funding_rates;
      case MSXJCFuturesInforsPageType.RiskProtectionFund:
        return context.l10n().futures_risk_protection_fund;
      case MSXJCFuturesInforsPageType.ContractIndex:
        return context.l10n().futures_contract_index;
      case MSXJCFuturesInforsPageType.TradingRules:
        return context.l10n().futures_trading_rules;
      case MSXJCFuturesInforsPageType.RiskLimits:
        return context.l10n().futures_risk_limits;
    }
  }
}

// 杠杆模式: 1高级，2简约
enum MSXJCLeverModeType {
  None(0),
  ReductionMode(2), // 简约模式
  AdvancedMode(1); // 高级模式

  const MSXJCLeverModeType(this.value);

  final int value;

  static MSXJCLeverModeType fromValue(dynamic value) =>
      MSXJCLeverModeType.values
          .firstOrNullWhere((element) => element.value == value) ??
      MSXJCLeverModeType.ReductionMode;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCLeverModeType.None:
        return "";
      case MSXJCLeverModeType.ReductionMode:
        return context.l10n().lever_reduction_mode;
      case MSXJCLeverModeType.AdvancedMode:
        return context.l10n().lever_advanced_mode;
    }
  }

  String tips(BuildContext context) {
    switch (this) {
      case MSXJCLeverModeType.None:
        return "";
      case MSXJCLeverModeType.ReductionMode:
        return context.l10n().lever_reduction_mode_tips;
      case MSXJCLeverModeType.AdvancedMode:
        return context.l10n().lever_advanced_mode_tips;
    }
  }
}
