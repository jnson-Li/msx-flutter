import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_constants/msx_pay_sub_tx_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';

class MSXPayTransactionWidget extends StatelessWidget {
  final MSXPayTransactionModel transactionModel;
  final int userID;

  const MSXPayTransactionWidget({
    super.key,
    required this.transactionModel,
    required this.userID,
  });

  @override
  Widget build(BuildContext context) {
    final leftTitle = _getTransactionDirectionText(context, transactionModel, userID);
    final amountStr = _getFormattedAmount(transactionModel, userID);
    final rightTitle = '$amountStr ${transactionModel.currency?.toUpperCase() ?? ''}';
    final time =
        transactionModel.createTime != null ? transactionModel.createTime!.formatAsDateTime() : '';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          SizedBox(
            width: MSXUIConstants.px_24,
            height: MSXUIConstants.px_24,
            child: SvgPicture.asset(
              context.asset(getFoundTypeIcon(transactionModel), noDark: true),
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.px_16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 70),
                        child: Text(
                          leftTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.cvColors().textFirst.s14W500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      rightTitle,
                      maxLines: 1,
                      style: context.cvColors().textFirst.s14W500,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(time, style: context.cvColors().textThird.s12W400),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          _getTxStatusText(context, transactionModel.status ?? -1),
                          style: context.font12().copyWith(
                                color: _getTxStatusColor(context, transactionModel.status ?? -1),
                                height: 1.33333,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 新增字段显示 101-扫码付款 202-扫码收款 301-转账付款 302-转账收款 401-充值付款 402-充值收款
/// 501-理财申购付款 501-理财申购收款 601-理财赎回付款 602-理财赎回收款 701-入金付款 702-入金收款
/// 801-出金付款 802-出金收款 901-扫码支付付款 902-扫码支付收款 1001-扫码支付手续费付款
/// 1002-扫码支付手续费收款 1101-退款付款 1102-退款收款
///subTxType类型对应图标
String getFoundTypeIcon(MSXPayTransactionModel tx) {
  switch (tx.subTxType) {
    case 101:
    case 202:
    case 901:
    case 902:
    case 1001:
    case 1002:
      return MsximageAsset.assetSvgMsxJucardJcRecordReceiptIcon;
    case 301:
    case 302:
      return MsximageAsset.assetSvgMsxJucardJcRecordTransferIcon;
    case 401:
    case 402:
      return MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon;
    case 501:
    case 502:
    case 601:
    case 602:
      return MsximageAsset.assetSvgMsxJucardJcRecordFinancialManagementIcon;
    case 701:
    case 702:
      return MsximageAsset.assetSvgMsxJucardJcRecordDepositIcon;
    case 801:
    case 802:
      return MsximageAsset.assetSvgMsxJucardJcRecordSellIcon;
    case 1101:
    case 1102:
      return MsximageAsset.assetSvgMsxJucardJcRecordRefundIcon;
    default:
      return MsximageAsset.assetSvgMsxJucardJcRecordCommonIcon;
  }
}

String _getFormattedAmount(MSXPayTransactionModel tx, int currentUserId) {
  if (tx.fundFlow == null) {
    return tx.amountStr ?? '--';
  }
  return '${(tx.fundFlow ?? 0) < 0 ? '-' : '+'}${tx.amountStr ?? '--'}';
}

String _getTransactionDirectionText(
    BuildContext context, MSXPayTransactionModel tx, int currentUserId) {
  switch (tx.subTxType) {
    case MSXPaySubTxType.scanPay:
      return '${context.l10n().msx_pay_pay} - ${tx.payeeName}';
    case MSXPaySubTxType.scanReceive:
      return '${context.l10n().msx_pay_receipt} - ${tx.payerName}';
    case MSXPaySubTxType.transferPay:
      return '${context.l10n().msx_pay_transfer} - ${tx.payeeName}';
    case MSXPaySubTxType.transferReceive:
      return '${context.l10n().msx_pay_transfer} - ${tx.payerName}';
    case MSXPaySubTxType.rechargePay:
      return '';
    case MSXPaySubTxType.rechargeReceive:
      return '';
    case MSXPaySubTxType.financeBuyPay:
      return '';
    case MSXPaySubTxType.financeBuyReceive:
      return '';
    case MSXPaySubTxType.financeRedeemPay:
      return '';
    case MSXPaySubTxType.financeRedeemReceive:
      return '';
    case MSXPaySubTxType.depositPay:
      return context.l10n().msx_pay_fiat_deposit;
    case MSXPaySubTxType.depositReceive:
      return context.l10n().msx_pay_fiat_deposit;
    case MSXPaySubTxType.withdrawPay:
      return context.l10n().msx_pay_remiitance;
    case MSXPaySubTxType.withdrawReceive:
      return context.l10n().msx_pay_remiitance;
    case MSXPaySubTxType.qrPayPay:
      return '${context.l10n().msx_pay_pay} - ${tx.payeeName}';
    case MSXPaySubTxType.qrPayReceive:
      return '${context.l10n().msx_pay_receipt} - ${tx.payerName}';
    case MSXPaySubTxType.refundPay:
      return '${context.l10n().msx_pay_refund} - ${tx.payeeName}';
    case MSXPaySubTxType.refundReceive:
      return '${context.l10n().msx_pay_refund} - ${tx.payerName}';
    default:
      return '-';
  }
}

List<String> _getTransactionDirectionTextFowTwoLine(
    BuildContext context, MSXPayTransactionModel tx, int currentUserId) {
  switch (tx.subTxType) {
    case MSXPaySubTxType.scanPay:
      return ['${context.l10n().msx_pay_pay} -', '${tx.payeeName}'];
    case MSXPaySubTxType.scanReceive:
      return ['${context.l10n().msx_pay_receipt} -', '${tx.payerName}'];
    case MSXPaySubTxType.transferPay:
      return ['${context.l10n().msx_pay_transfer} -', '${tx.payeeName}'];
    case MSXPaySubTxType.transferReceive:
      return ['${context.l10n().msx_pay_transfer} -', '${tx.payerName}'];
    case MSXPaySubTxType.rechargePay:
      return ['', ''];
    case MSXPaySubTxType.rechargeReceive:
      return ['', ''];
    case MSXPaySubTxType.financeBuyPay:
      return ['', ''];
    case MSXPaySubTxType.financeBuyReceive:
      return ['', ''];
    case MSXPaySubTxType.financeRedeemPay:
      return ['', ''];
    case MSXPaySubTxType.financeRedeemReceive:
      return ['', ''];
    case MSXPaySubTxType.depositPay:
      return ['${context.l10n().msx_pay_deposit}', ''];
    case MSXPaySubTxType.depositReceive:
      return ['${context.l10n().msx_pay_deposit}', ''];
    case MSXPaySubTxType.withdrawPay:
      return [context.l10n().msx_pay_remiitance, ''];
    case MSXPaySubTxType.withdrawReceive:
      return [context.l10n().msx_pay_remiitance, ''];
    case MSXPaySubTxType.qrPayPay:
      return ['${context.l10n().msx_pay_pay} -', '${tx.payeeName}'];
    case MSXPaySubTxType.qrPayReceive:
      return ['${context.l10n().msx_pay_receipt} -', '${tx.payerName}'];
    case MSXPaySubTxType.refundPay:
      return ['${context.l10n().msx_pay_refund} -', '${tx.payeeName}'];
    case MSXPaySubTxType.refundReceive:
      return ['${context.l10n().msx_pay_refund} -', '${tx.payerName}'];
    default:
      return ['', ''];
  }
}

String _getTxStatusText(BuildContext context, int status) {
  switch (status) {
    case 1:
      return '${context.l10n().msx_pay_processing}';
    case 2:
      return '${context.l10n().msx_pay_success}';
    case 3:
      return '${context.l10n().msx_pay_fail}';
    default:
      return '';
  }
}

Color _getTxStatusColor(BuildContext context, int status) {
  switch (status) {
    case 1: // 处理中 - 灰色
      return context.cvColors().textSecond;
    case 2: // 成功 - 绿色
      return context.cvColors().textThird;
    case 3: // 失败 - 红色
    case 4: // 撤销 - 红色
      return context.cvColors().textError;
    default:
      return context.cvColors().textThird;
  }
}
