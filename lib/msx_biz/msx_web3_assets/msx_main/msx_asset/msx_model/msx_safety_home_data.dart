import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_web3_home_assets_model.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';

class MSXSafetyHomeData {
  String? totalBalance;
  List<MSXSafetyCoinListData>? list; //要显示的
  List<SafetyWalletCurrency>? spotList; //现货的列表原数据，请求接口的数据
  List<SafetyWeb3HomeListData>? web3List; //web3的列表原数据，请求接口的数据

  MSXSafetyHomeData({this.totalBalance, this.list, this.spotList, this.web3List});
}

class MSXSafetyCoinListData {
  String? icon;
  String? currency;
  String? chain;
  int? chainId;
  bool? isMain;
  String? amount;
  String? usdtPrice;
  String? usdtAmount;
  int? currencyId;
  String? contract;
  int? depositWithdrawEnabled; //是否开启保险库钱包充提, 0:关闭,1:开启 (NO, YES)
  int? displayEnabled; //是否展示, 0:不展示,1:展示 (NO, YES)
  int? decimal; //18
  int? withdrawChainId;
  int? id;

  ///单次最小充值金额
  String? depositMinAmount;

  ///单次最小提币金额
  String? withdrawMinAmount;

  ///提现精度
  int? withdrawPrecision;

  ///转账网络充值状态(0关闭 1开放)
  int? depositStatus;

  ///转账网络提现状态(0关闭 1开放)
  int? withdrawStatus;

  ///币种关联转账网络充值状态(0关闭 1开放)
  int? relationDepositStatus;

  ///币种关联转账网络提现状态(0关闭 1开放)
  int? relationWithdrawStatus;
  RxBool canSee;//列表数据是否可见

  MSXSafetyCoinListData({
    this.icon,
    this.currency,
    this.chain,
    this.chainId,
    this.isMain,
    this.amount,
    this.usdtPrice,
    this.usdtAmount,
    this.currencyId,
    this.contract,
    this.depositWithdrawEnabled,
    this.displayEnabled,
    this.decimal,
    this.id,
    this.depositMinAmount,
    this.withdrawMinAmount,
    this.withdrawPrecision,
    this.depositStatus,
    this.withdrawStatus,
    this.relationDepositStatus,
    this.relationWithdrawStatus,
    this.withdrawChainId,
    bool canSee = true,
  }) : canSee = RxBool(canSee);
}
