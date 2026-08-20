
import 'package:json_annotation/json_annotation.dart';
part 'msx_saftey_wallet_spot_model.g.dart';

@JsonSerializable()
class SafetyWalletInfo {
  ///用户ID	
  final int userId;
  ///保险库钱包开启状态枚举 0-未开启 1-已开启 2-已停用 (0: CLOSED, 1: OPENED, 2: DISABLED)	
  final int openStatus;
  ///绑定保险库钱包的状态枚举 0-未绑定 1-已绑定 2-已解绑 (0: UNBOUND, 1: BOUND, 2: UNBINDED)	
  final int bindStatus;
  ///保险库钱包地址	
  final String address;
  ///现货账户充入保险库钱包时的gas费模式, 0: 公司代付, 1: 用户自付 (0: COMPANY_PAID, 1: USER_PAID)	
  final int? gasMode;
  ///保险库功能入口是否启用	
  final bool enable;
  ///充入保险库钱包的最小gas费	
  final double? minGasFee;

  ///用户的保险库钱包id
  final int? id;
  ///自动存入开关状态， 0-关闭 1-全部开启 2-部分开启 (CLOSED, ALL_OPENED, PARTIAL_OPENED)
  final int? autoTransfer;

  SafetyWalletInfo({
    required this.userId,
    required this.openStatus,
    required this.bindStatus,
    required this.address,
    required this.enable,
    required this.id,
    required this.autoTransfer,
    this.gasMode,
    this.minGasFee,
  });

  factory SafetyWalletInfo.fromJson(Map<String, dynamic> json) =>
      _$SafetyWalletInfoFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyWalletInfoToJson(this);
}


@JsonSerializable()
class SafetyWalletCurrency {

  ///币种关联转账网络id 区块链转账必需	
  final int id;

  ///币种ID
  final int currencyId;
  ///币种名称	
  final String currency;
  ///链ID
  final int chainId;
  ///链名称
  final String chain;
  ///代币合约信息	
  String contract;
  ///是否开启保险库钱包充提, 0:关闭,1:开启 (NO, YES)	
  final int depositWithdrawEnabled;
  ///是否展示, 0:不展示,1:展示 (NO, YES)
  final int displayEnabled;

  ///单次最小充值金额	
  final String depositMinAmount;
  ///单次最小提币金额
  final String withdrawMinAmount;
  ///提现精度
  final int withdrawPrecision;
  ///转账网络充值状态(0关闭 1开放)
  final int depositStatus;
  ///转账网络提现状态(0关闭 1开放)
  final int withdrawStatus;
  ///币种关联转账网络充值状态(0关闭 1开放)	
  final int relationDepositStatus;
  ///币种关联转账网络提现状态(0关闭 1开放)	
  final int relationWithdrawStatus;

  SafetyWalletCurrency({required this.id, required this.currencyId, required this.currency, required this.chainId, required this.chain, required this.contract, required this.depositWithdrawEnabled, required this.displayEnabled, required this.depositMinAmount, required this.withdrawMinAmount, required this.withdrawPrecision, required this.depositStatus, required this.withdrawStatus, required this.relationDepositStatus, required this.relationWithdrawStatus,});
  
  factory SafetyWalletCurrency.fromJson(Map<String, dynamic> json) => _$SafetyWalletCurrencyFromJson(json);

  Map<String, dynamic> toJson() => _$SafetyWalletCurrencyToJson(this);
}


extension SafetyWalletChainInfoProperty on SafetyWalletCurrency {
  canDeposit() {
    if (depositStatus == null || relationDepositStatus == null) {
      return false;
    }
    if (depositStatus!.toInt() == 0 || relationDepositStatus!.toInt() == 0) {
      return false;
    }
    return true;
  }

  canWithdraw() {
    if (withdrawStatus == null || relationWithdrawStatus == null) {
      return false;
    }
    if (withdrawStatus!.toInt() == 0 || relationWithdrawStatus!.toInt() == 0) {
      return false;
    }
    return true;
  }
}