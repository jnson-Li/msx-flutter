import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXWalletContractApiType {
  /// U本位
  FUTURES_U_API('future-u'),

  /// 币本位
  FUTURES_C_API('future-c'),

  /// 链上账户
  CE_DEFI('ce-defi'),

  ///资金账户
  MSX_PAY('ju-pay');

  const MSXWalletContractApiType(this.value);

  final String value;

  static MSXWalletContractApiType? fromString(dynamic value) =>
      MSXWalletContractApiType.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 合约类型
enum MSXWalletContractType {
  /// U本位
  FUTURES_U('FUTURES_U'),

  /// 币本位
  FUTURES_C('FUTURES_C');

  const MSXWalletContractType(this.value);

  final String value;

  static MSXWalletContractType? fromString(dynamic value) =>
      MSXWalletContractType.values
          .firstOrNullWhere((element) => element.value == value);
}

enum MSXFinanialProductEnum {
  //1-抢购活动/2-新币staking/3-POS锁仓/4-定期宝/5-活期宝/6-云算力
  ALL(-1),
  SNAPUP(1),
  AUDITED(2),
  COINSTAKING(3),
  REGULARTREASURE(4),
  DEMANDTREASURE(5),
  COMPUTINGPOWER(6);

  const MSXFinanialProductEnum(this.value);

  final int value;

  static MSXFinanialProductEnum? fromString(dynamic value) =>
      MSXFinanialProductEnum.values
          .firstOrNullWhere((element) => element.value == value);
}
enum MSXDepositStatus {
   pending, //进行中
   success, //成功
    failure, //失败
}
extension MSXDepositStatusExtension on MSXDepositStatus {
  static MSXDepositStatus value(int value) {
    switch (value) {
      case 2:
        return MSXDepositStatus.pending;
      case 3:
        return MSXDepositStatus.success;
      case 4:
        return MSXDepositStatus.failure;
      default:
        return MSXDepositStatus.success;
    }
  }

  SvgPicture image() {
    switch (this) {
      case MSXDepositStatus.success:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillOk);
      case MSXDepositStatus.pending:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillProgressing);
      case MSXDepositStatus.failure:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillFailure);
    }
  }

  String text(BuildContext context) {
    switch (this) {
      case MSXDepositStatus.pending:
        return context.l10n().wallet_deposit_pending;
      case MSXDepositStatus.success:
        return context.l10n().withdraw_success;
      case MSXDepositStatus.failure:
        return context.l10n().wallet_deposit_failure;
    }
  }
}

enum MSXBillDetailEnum {
  deposite("1"), //充值
  withdrawl("2"), // 提现
  distribute("3"); //分发

  const MSXBillDetailEnum(this.value);

  final String value;

  static MSXBillDetailEnum? fromString(dynamic value) => MSXBillDetailEnum.values
      .firstOrNullWhere((element) => element.value == value);
}

enum MSXWithdrawStatus {
  submit, //提交审核 客户端没有此状态，用户提现后，默认变为审核中状态
  audit, // 审核中
  review, //复审中
  transferCoin, //打币中
  success, //成功
  failure, //失败
  cancel, //取消
  hasAudit, // 已审核
}

extension MSXWithdrawStatusExtension on MSXWithdrawStatus {
  static MSXWithdrawStatus value(int value) {
    switch (value) {
      case -1:
        return MSXWithdrawStatus.submit;
      case 0:
        return MSXWithdrawStatus.audit;
      case 6:
        return MSXWithdrawStatus.review;
      case 2:
        return MSXWithdrawStatus.transferCoin;
      case 3:
        return MSXWithdrawStatus.success;
      case 4:
        return MSXWithdrawStatus.failure;
      case 5:
        return MSXWithdrawStatus.cancel;
      case 1:
        return MSXWithdrawStatus.hasAudit;
      default:
        return MSXWithdrawStatus.success;
    }
  }

  SvgPicture image() {
    switch (this) {
      case MSXWithdrawStatus.success:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillOk);
      case MSXWithdrawStatus.transferCoin:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillProgressing);
      case MSXWithdrawStatus.audit:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillAudit);
      case MSXWithdrawStatus.hasAudit:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillAudit);
      case MSXWithdrawStatus.failure:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillFailure);
      case MSXWithdrawStatus.review:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillProgressing);
      case MSXWithdrawStatus.cancel:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillFailure);
      case MSXWithdrawStatus.submit:
        return SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsSpotBillProgressing);
    }
  }

  String text(BuildContext context) {
    switch (this) {
      case MSXWithdrawStatus.audit:
        return context.l10n().wallet_withdraw_status_review;
      case MSXWithdrawStatus.review:
        return context.l10n().withdraw_review;
      case MSXWithdrawStatus.transferCoin:
        return context.l10n().withdraw_coining;
      case MSXWithdrawStatus.hasAudit:
        return context.l10n().withdraw_coining;
      case MSXWithdrawStatus.success:
        return context.l10n().withdraw_success;
      case MSXWithdrawStatus.failure:
        return context.l10n().wallet_deposit_failure;
      case MSXWithdrawStatus.cancel:
        return context.l10n().wallet_deposit_cancel;
      case MSXWithdrawStatus.submit:
        return context.l10n().withdraw_apply;
    }
  }
}

/// 盈亏分析账户类型
enum MSXAnalysisAccountType {
  /// 总览
  all('all'),

  /// 现货
  spot('spot'),

  /// u本位合约
  futureU('futures_u'),

  /// 币本位合约
  futureC('futures_c');

  const MSXAnalysisAccountType(this.value);

  final String value;

  static MSXAnalysisAccountType? fromString(dynamic value) =>
      MSXAnalysisAccountType.values
          .firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXAnalysisAccountType.all:
        return context.l10n().analysis_asset_overview;
      case MSXAnalysisAccountType.spot:
        return context.l10n().spot_account;
      case MSXAnalysisAccountType.futureU:
      case MSXAnalysisAccountType.futureC:
        return context.l10n().wallet_contract_account;
    }
  }
}
