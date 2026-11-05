import 'package:dartx/dartx.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

///理财相关数据
const String FINANCE_SUBSCRIBE = "FINANCE_SUBSCRIBE";
const String FINANCE_REDEEM = "FINANCE_REDEEM";
const String FINANCE_INTEREST = "FINANCE_INTEREST";
const String DEMAND_SAVING = "DEMAND_SAVING";
const String HASH_RATE = "HASH_RATE";
const String LAUNCH_POOL = "LAUNCH_POOL";
const String POS_STAKING = "POS_STAKING";
const String RUSH = "RUSH";
const String TIME_SAVING = "TIME_SAVING";
const String SHARK_FIN = "SHARK_FIN";
const String IDO = 'IDO';
const String DISCOUNT = 'DISCOUNT';
const String AIR_DROP = 'AIR_DROP';

enum MSXSpotFundsHistoryTag {
  Deposit("Deposit"), //充值
  Withdraw("Withdraw"), //提现
  MSXTransfer("MCMTransfer"), //划转
  ExchangeXT("ExchangeXT"), //兑换JC
  OTCBuy("OTCBuy"), //买币
  NFT("NFT"), //NFT
  Trade("Trade"), //交易
  Distribute("Distribute"), //分发
  Financial("Financial"), // 理财
  launchpad('Launchpad'), // launchpad&launchPool
  StakingLending("StakingLending"), // 质押借贷
  Event("Event"); // 事件合约

  final String value;

  const MSXSpotFundsHistoryTag(this.value);

  static MSXSpotFundsHistoryTag? fromString(dynamic value) =>
      MSXSpotFundsHistoryTag.values.firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXSpotFundsHistoryTag.Deposit:
        return context.l10n().wallet_recharge;
      case MSXSpotFundsHistoryTag.Withdraw:
        return context.l10n().wallet_withdrawal;
      case MSXSpotFundsHistoryTag.MSXTransfer:
        return context.l10n().wallet_transfer;
      case MSXSpotFundsHistoryTag.ExchangeXT:
        return context.l10n().wallet_exchange_jc;
      case MSXSpotFundsHistoryTag.OTCBuy:
        return context.l10n().wallet_buycoin;
      case MSXSpotFundsHistoryTag.NFT:
        return "NFT";
      case MSXSpotFundsHistoryTag.Trade:
        return context.l10n().deal_record;
      case MSXSpotFundsHistoryTag.Distribute:
        return context.l10n().wallets_distribute;
      case MSXSpotFundsHistoryTag.Financial:
        return context.l10n().wallet_financial;
      case MSXSpotFundsHistoryTag.launchpad:
        return 'Launchpad';
      case MSXSpotFundsHistoryTag.StakingLending:
        return context.l10n().borrowing;
      case MSXSpotFundsHistoryTag.Event:
        return context.l10n().jc_event;
    }
  }
}

/// SUBMIT(-1, "提交", "提现: 未冻结"),
/// REVIEW(0, "审核中", "提现: 已冻结,待审核"),
/// AUDITED(1, "已审核", "提现: 已审核,发送钱包,待上链"),前端兼容显示成：打币中
/// PENDING(2, "打币中(已上链)", "充值/提现: 已上链"),
/// SUCCESS(3, "成功", "完成"),
/// FAIL(4, "失败", "失败"),
/// CANCEL(5, "取消", "已取消"),
/// AUDITED_AGAIN(6,"复审中","复审中")
enum MSXSpotFundsHistoryStatus {
  SUBMIT(-1),
  REVIEW(0),
  AUDITED(1),
  PENDING(2),
  SUCCESS(3),
  FAIL(4),
  CANCEL(5),
  AUDITED_AGAIN(6);

  final int value;

  const MSXSpotFundsHistoryStatus(this.value);

  static MSXSpotFundsHistoryStatus? fromInt(dynamic value) =>
      MSXSpotFundsHistoryStatus.values.firstOrNullWhere((element) => element.value == value);
}

String getSpotDepositStatus(BuildContext context, int? type) {
  switch (type) {
    case -1:
      return context.l10n().withdraw_apply;
    case 0:
      return context.l10n().wallet_withdraw_status_review;
    case 1:
      return context.l10n().wallet_deposit_pending;
    case 2:
      return context.l10n().wallet_deposit_pending;
    case 3:
      return context.l10n().wallet_deposit_succeed;
    case 4:
      return context.l10n().wallet_deposit_failure;
    case 5:
      return context.l10n().wallet_deposit_cancel;
    case 6:
      return context.l10n().withdraw_review;
    default:
      return '';
  }
}

String getSpotWithdrawStatus(BuildContext context, int? type) {
  switch (type) {
    case -1:
      return context.l10n().wallet_withdraw_status_submit;
    case 0:
      return context.l10n().wallet_withdraw_status_review;
    case 1:
      return context.l10n().withdraw_coining;
    case 2:
      return context.l10n().withdraw_coining;
    case 3:
      return context.l10n().withdraw_success;
    case 4:
      return context.l10n().wallet_deposit_failure;
    case 5:
      return context.l10n().wallet_deposit_cancel;
    case 6:
      return context.l10n().withdraw_review;
    default:
      return '';
  }
}

String getBuyCoinStatus(BuildContext context, int? type) {
  switch (type) {
    case 0:
      return context.l10n().otc_order_pay_status_one;
    case 1:
      return context.l10n().otc_order_pay_status_two;
    case 2:
      return context.l10n().otc_order_pay_status_three;
    case 3:
      return context.l10n().otc_order_pay_status_four;
    case 4:
      return context.l10n().otc_order_pay_status_five;
    case 5:
      return context.l10n().otc_order_pay_status_six;
    case 6:
      return context.l10n().otc_order_pay_status_seven;
    case 7:
      return context.l10n().otc_order_pay_status_eight;
    case 8:
      return context.l10n().otc_order_pay_status_nine;
    case 9:
      return context.l10n().otc_order_pay_status_ten;
    default:
      return context.l10n().otc_order_pay_status_ten;
  }
}

/// 划转记录方向里的账户。未识别的类型仍按现货展示。
enum MSXTransferDirectionAccount {
  spot,
  margin,
  usdtFutures,
  coinFutures,
  chain,
  msxPay,
  stock,
  fund,
  rwaSpot,
  rwaContract,
}

MSXTransferDirectionAccount transferDirectionAccount(String? type) {
  switch (type?.trim().toUpperCase()) {
    case 'LEVER':
      return MSXTransferDirectionAccount.margin;
    case 'FUTURES_U':
      return MSXTransferDirectionAccount.usdtFutures;
    case 'FUTURES_C':
      return MSXTransferDirectionAccount.coinFutures;
    case 'CE_DEFI':
      return MSXTransferDirectionAccount.chain;
    case 'JU_PAY':
      return MSXTransferDirectionAccount.msxPay;
    case 'EQUITY':
      return MSXTransferDirectionAccount.stock;
    case 'FUND':
      return MSXTransferDirectionAccount.fund;
    case 'RWA_SPOT':
      return MSXTransferDirectionAccount.rwaSpot;
    case 'FUTURES_RWA_U':
      return MSXTransferDirectionAccount.rwaContract;
    case 'SPOT':
    default:
      return MSXTransferDirectionAccount.spot;
  }
}

String getTransferAccount(BuildContext context, String? type) {
  switch (transferDirectionAccount(type)) {
    case MSXTransferDirectionAccount.margin:
      return context.l10n().wallet_lever_account_f;
    case MSXTransferDirectionAccount.usdtFutures:
      return context.l10n().wallet_crypto_contract_account;
    case MSXTransferDirectionAccount.coinFutures:
      return context.l10n().wallet_b_contract_account_f;
    case MSXTransferDirectionAccount.chain:
      return context.l10n().wallet_b_chain_account_f;
    case MSXTransferDirectionAccount.msxPay:
      return context.l10n().wallet_b_jupay_account_f;
    case MSXTransferDirectionAccount.stock:
      return context.l10n().home_stocks;
    case MSXTransferDirectionAccount.fund:
      return context.l10n().wallet_new_funding_account;
    case MSXTransferDirectionAccount.rwaSpot:
      return context.l10n().wallet_rwa_spot_tab;
    case MSXTransferDirectionAccount.rwaContract:
      return context.l10n().wallet_rwa_contract_tab;
    case MSXTransferDirectionAccount.spot:
      return context.l10n().wallet_crypto_spot_account;
  }
}

String getFinancialOrderType(BuildContext context, String? type) {
  switch (type?.toUpperCase()) {
    case "FINANCE_REDEEM":
      return context.l10n().redemption;
    case "FINANCE_SUBSCRIBE":
      return context.l10n().finance_subscribe;
    case "FINANCE_INTEREST":
      return context.l10n().finance_interest;
    default:
      return context.l10n().redemption;
  }
}

String getFinancialProductType(BuildContext context, String? type) {
  switch (type?.toUpperCase()) {
    case "DEMAND_SAVING":
      return context.l10n().finance_demand_saving;
    case "HASH_RATE":
    case "RATE_CYCLICAL":
    case "RATE_PERSISTENT":
      return context.l10n().finance_hase_rate;
    case "LAUNCH_POOL":
      return context.l10n().finance_launch_pool;
    case "POS_STAKING":
      return context.l10n().finance_pos_stack;
    case "RUSH":
      return context.l10n().finance_rush;
    case "TIME_SAVING":
      return context.l10n().finance_time_saving;
    case "SHARK_FIN":
      return context.l10n().finance_sharkfin;
    default:
      return context.l10n().finance_demand_saving;
  }
}

String getLendProduceType(BuildContext context, String? type) {
  switch (type?.toUpperCase()) {
    case "FINANCE_PLEDGE_DEDUCTION":
      return context.l10n().staking_deductions;
    case "FINANCE_PLEDGE_RETURN":
      return context.l10n().stake_refund;
    case "FINANCE_LOAN_LENDING":
      return context.l10n().lending_and_lending;
    case "FINANCE_LOAN_REPAYMENT":
      return context.l10n().loan_repayment;
    case "FINANCE_FORCE_LIQUIDATE_RETURN":
      return context.l10n().forced_liquidation_return;
    default:
      return context.l10n().staking_deductions;
  }
}

enum MSXStakingLendingTypeTag {
  FINANCE_PLEDGE_DEDUCTION("FINANCE_PLEDGE_DEDUCTION"), //质押扣减
  FINANCE_PLEDGE_RETURN("FINANCE_PLEDGE_RETURN"), //质押退还
  FINANCE_LOAN_LENDING("FINANCE_LOAN_LENDING"), //借贷放款
  FINANCE_LOAN_REPAYMENT("FINANCE_LOAN_REPAYMENT"), //借贷还款
  FINANCE_FORCE_LIQUIDATE_RETURN("FINANCE_FORCE_LIQUIDATE_RETURN"); //强平返还

  final String value;

  const MSXStakingLendingTypeTag(this.value);

  static MSXStakingLendingTypeTag? fromString(dynamic value) =>
      MSXStakingLendingTypeTag.values.firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXStakingLendingTypeTag.FINANCE_PLEDGE_DEDUCTION:
        return context.l10n().staking_deductions;
      case MSXStakingLendingTypeTag.FINANCE_PLEDGE_RETURN:
        return context.l10n().stake_refund;
      case MSXStakingLendingTypeTag.FINANCE_LOAN_LENDING:
        return context.l10n().lending_and_lending;
      case MSXStakingLendingTypeTag.FINANCE_LOAN_REPAYMENT:
        return context.l10n().loan_repayment;
      case MSXStakingLendingTypeTag.FINANCE_FORCE_LIQUIDATE_RETURN:
        return context.l10n().forced_liquidation_return;
    }
  }
}
