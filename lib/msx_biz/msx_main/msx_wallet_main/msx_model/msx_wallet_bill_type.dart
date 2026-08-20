import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

enum MSXWalletsBillType {
  deposit,
  withdraw,
  transfer,
  transfer_in,
  transfer_out,
  otc,
  otc_buy,
  otc_sell,
  system,
  system_add,
  system_frozen_reduce,
  system_sub,
  nft,
  nft_add,
  nft_sub,
  nft_frozen_reduce,
  finance_subscribe,
  finance_redeem,
  finance_interest,
  finance,
  launchpad,
  ieoAdd,
  ieoSub,
  discountSub,
  discountAdd,
  airdropAdd,
  exceedSub,
  exceedAdd,
  exceedRefund,
  partyAdd,
  fee,
  borrowing,
  all,
}

extension MSXWalletsBillTypeExtension on MSXWalletsBillType {
  String get types {
    switch (this) {
      case MSXWalletsBillType.deposit:
        return "DEPOSIT";
      case MSXWalletsBillType.withdraw:
        return "WITHDRAW";
      case MSXWalletsBillType.transfer:
        return "TRANSFER_IN,TRANSFER_OUT";
      case MSXWalletsBillType.transfer_in:
        return "TRANSFER_IN";
      case MSXWalletsBillType.transfer_out:
        return "TRANSFER_OUT";
      case MSXWalletsBillType.otc:
        return "OTC_BUY,OTC_SELL";
      case MSXWalletsBillType.otc_buy:
        return "OTC_BUY";
      case MSXWalletsBillType.otc_sell:
        return "OTC_SELL";
      case MSXWalletsBillType.system:
        return "SYSTEM_ADD,SYSTEM_SUB,SYSTEM_FROZEN_REDUCE";
      case MSXWalletsBillType.system_add:
      case MSXWalletsBillType.system_sub:
      case MSXWalletsBillType.system_frozen_reduce:
      case MSXWalletsBillType.nft:
        return "NFT_ADD,NFT_SUB,NFT_FROZEN_REDUCE";
      case MSXWalletsBillType.all:
        return "DEPOSIT,WITHDRAW,TRANSFER_IN,TRANSFER_OUT,OTC_BUY,OTC_SELL,SYSTEM_ADD,SYSTEM_SUB,SYSTEM_FROZEN_REDUCE,NFT_ADD,NFT_SUB,NFT_FROZEN_REDUCE,FINANCE_SUBSCRIBE,FINANCE_REDEEM,FINANCE_INTEREST,IEO_ADD,IEO_SUB,FEE,FINANCE_PLEDGE_DEDUCTION,FINANCE_PLEDGE_RETURN,FINANCE_LOAN_LENDING,FINANCE_LOAN_REPAYMENT,FINANCE_FORCE_LIQUIDATE_RETURN,IEO_SUB,IEO_ADD,DISCOUNT_SUB,DISCOUNT_ADD,AIR_DROP_ADD,EXCEED_SUB,EXCEED_ADD,EXCEED_ADD,PARTY_ADD";
      case MSXWalletsBillType.nft_add:
      case MSXWalletsBillType.nft_sub:
      case MSXWalletsBillType.nft_frozen_reduce:
      case MSXWalletsBillType.finance:
        return "FINANCE_SUBSCRIBE,FINANCE_REDEEM,FINANCE_INTEREST";
      case MSXWalletsBillType.fee:
        return "FEE";
      case MSXWalletsBillType.borrowing:
        return "FINANCE_PLEDGE_DEDUCTION,FINANCE_PLEDGE_RETURN,FINANCE_LOAN_LENDING,FINANCE_LOAN_REPAYMENT,FINANCE_FORCE_LIQUIDATE_RETURN";
      case MSXWalletsBillType.finance_interest:
      case MSXWalletsBillType.finance_redeem:
      case MSXWalletsBillType.finance_subscribe:
        return "";
      case MSXWalletsBillType.launchpad:
      case MSXWalletsBillType.ieoAdd:
      case MSXWalletsBillType.ieoSub:
      case MSXWalletsBillType.discountSub:
      case MSXWalletsBillType.discountAdd:
      case MSXWalletsBillType.airdropAdd:
      case MSXWalletsBillType.exceedSub:
      case MSXWalletsBillType.exceedAdd:
      case MSXWalletsBillType.exceedRefund:
      case MSXWalletsBillType.partyAdd:
        return 'IEO_SUB,IEO_ADD,DISCOUNT_SUB,DISCOUNT_ADD,AIR_DROP_ADD,EXCEED_SUB,EXCEED_ADD,EXCEED_REFUND,PARTY_ADD,EXCEED_ADD,EXCEED_SUB,EXCEED_REFUND';
    }
  }

  static MSXWalletsBillType getType(String type) {
    switch (type) {
      case 'DEPOSIT':
        return MSXWalletsBillType.deposit;
      case 'WITHDRAW':
        return MSXWalletsBillType.withdraw;
      case 'TRANSFER_IN':
        return MSXWalletsBillType.transfer_in;
      case 'TRANSFER_OUT':
        return MSXWalletsBillType.transfer_out;
      case 'TRANSFER':
        return MSXWalletsBillType.transfer;
      case 'OTC':
        return MSXWalletsBillType.otc;
      case 'OTC_BUY':
        return MSXWalletsBillType.otc_buy;
      case 'OTC_SELL':
        return MSXWalletsBillType.otc_sell;
      case 'SYSTEM':
        return MSXWalletsBillType.system;
      case 'SYSTEM_ADD':
        return MSXWalletsBillType.system_add;
      case 'SYSTEM_SUB':
        return MSXWalletsBillType.system_sub;
      case 'SYSTEM_FROZEN_REDUCE':
        return MSXWalletsBillType.system_frozen_reduce;
      case 'NFT':
        return MSXWalletsBillType.nft;
      case 'NFT_ADD':
        return MSXWalletsBillType.nft_add;
      case 'NFT_SUB':
        return MSXWalletsBillType.nft_sub;
      case 'NFT_FROZEN_REDUCE':
        return MSXWalletsBillType.nft_frozen_reduce;
      case "FINANCE_SUBSCRIBE":
        return MSXWalletsBillType.finance_subscribe;
      case "FINANCE_REDEEM":
        return MSXWalletsBillType.finance_redeem;
      case "FINANCE_INTEREST":
        return MSXWalletsBillType.finance_interest;
      case 'IEO_ADD':
        return MSXWalletsBillType.ieoAdd;
      case 'IEO_SUB':
        return MSXWalletsBillType.ieoSub;
      case 'DISCOUNT_SUB':
        return MSXWalletsBillType.ieoSub;
      case 'DISCOUNT_ADD':
        return MSXWalletsBillType.ieoAdd;
      case 'EXCEED_ADD':
        return MSXWalletsBillType.exceedAdd;
      case 'EXCEED_SUB':
        return MSXWalletsBillType.exceedSub;
      case 'EXCEED_REFUND':
        return MSXWalletsBillType.exceedRefund;
      case "FEE":
        return MSXWalletsBillType.fee;
      case "FINANCE_PLEDGE_DEDUCTION":
      case "FINANCE_PLEDGE_RETURN":
      case "FINANCE_LOAN_LENDING":
      case "FINANCE_LOAN_REPAYMENT":
      case "FINANCE_FORCE_LIQUIDATE_RETURN":
        return MSXWalletsBillType.borrowing;
      case 'AIR_DROP_ADD':
        return MSXWalletsBillType.airdropAdd;
      default:
        return MSXWalletsBillType.deposit;
    }
  }

  String desc(BuildContext context) {
    switch (this) {
      case MSXWalletsBillType.deposit:
        return context.l10n().wallet_recharge;
      case MSXWalletsBillType.withdraw:
        return context.l10n().wallet_withdrawal;
      case MSXWalletsBillType.transfer:
        return context.l10n().wallet_transfer;
      case MSXWalletsBillType.transfer_in:
        return context.l10n().wallet_transfer;
      case MSXWalletsBillType.transfer_out:
        return context.l10n().wallet_transfer;
      case MSXWalletsBillType.otc:
        return context.l10n().wallet_buycoin;
      case MSXWalletsBillType.otc_buy:
        return context.l10n().wallet_buycoin;
      case MSXWalletsBillType.otc_sell:
        return context.l10n().wallet_sellcoin;
      case MSXWalletsBillType.system:
        return context.l10n().wallets_distribute;
      case MSXWalletsBillType.system_add:
        return context.l10n().wallets_distribute;
      case MSXWalletsBillType.system_sub:
        return context.l10n().wallets_distribute;
      case MSXWalletsBillType.system_frozen_reduce:
        return context.l10n().wallets_distribute;
      case MSXWalletsBillType.all:
        return context.l10n().wallet_filte_all;
      case MSXWalletsBillType.nft:
        return "NFT";
      case MSXWalletsBillType.nft_add:
        return "NFT";
      case MSXWalletsBillType.nft_sub:
        return "NFT";
      case MSXWalletsBillType.nft_frozen_reduce:
        return "NFT";
      case MSXWalletsBillType.finance:
        return context.l10n().wallet_financial;
      case MSXWalletsBillType.finance_redeem:
        return context.l10n().finance_redeem;
      case MSXWalletsBillType.finance_interest:
        return context.l10n().finance_interest;
      case MSXWalletsBillType.finance_subscribe:
        return context.l10n().finance_subscribe;
      case MSXWalletsBillType.launchpad:
        return 'Launchpad';
      case MSXWalletsBillType.discountSub:
        return context.l10n().ieo_sub;
      case MSXWalletsBillType.discountAdd:
        return context.l10n().discount_add;
      case MSXWalletsBillType.airdropAdd:
        return context.l10n().air_drop_add;
      case MSXWalletsBillType.exceedSub:
        return context.l10n().exceed_sub;
      case MSXWalletsBillType.exceedAdd:
        return context.l10n().exceed_add;
      case MSXWalletsBillType.exceedRefund:
        return context.l10n().exceed_refund;
      case MSXWalletsBillType.partyAdd:
        return context.l10n().launchpad_party;
      case MSXWalletsBillType.ieoAdd:
        return context.l10n().discount_add;
      case MSXWalletsBillType.ieoSub:
        return context.l10n().ieo_sub;
      case MSXWalletsBillType.fee:
        return context.l10n().transaction_fees;
      case MSXWalletsBillType.borrowing:
        return context.l10n().borrowing;
      default:
        return "";
    }
  }
}
