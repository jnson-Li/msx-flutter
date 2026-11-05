import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_int_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_model.dart';

class MSXPayPaymentOrderCellWidget extends StatelessWidget {
  final MSXPayPaymentOrderModel orderModel;
  final int userID;
  final int transferTitle1LineStrLength;

  static int estimateMaxCharsPerLine({
    required TextStyle style,
    required double maxWidth,
  }) {
    final sampleText = '付款-252305@25你好好SampleTEST5432USDT'; // 混合英文大写小写
    final painter = TextPainter(
      text: TextSpan(text: sampleText, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final averageCharWidth = painter.width / sampleText.length;

    return (maxWidth / averageCharWidth).floor();
  }

  const MSXPayPaymentOrderCellWidget(
      {super.key,
      required this.orderModel,
      required this.userID,
      required this.transferTitle1LineStrLength});

  /// 新增字段显示 101-扫码付款 202-扫码收款 301-转账付款 302-转账收款 401-充值付款 402-充值收款
  /// 501-理财申购付款 501-理财申购收款 601-理财赎回付款 602-理财赎回收款 701-入金付款 702-入金收款
  /// 801-出金付款 802-出金收款 901-扫码支付付款 902-扫码支付收款 1001-扫码支付手续费付款
  /// 1002-扫码支付手续费收款 1101-退款付款 1102-退款收款
  String getFoundTypeIcon(MSXPayPaymentOrderModel tx) {
    switch (tx.txType) {
      case 1: // 扫码付款
      case 2:
        return MsximageAsset.assetSvgMsxJucardJcRecordReceiptIcon;
      case 3: // 转账
        return MsximageAsset.assetSvgMsxJucardJcRecordTransferIcon;
      case 4: // 充值
        return MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon;
      case 5: // 理财赎回
      case 6: // 理财申购
        return MsximageAsset.assetSvgMsxJucardJcRecordFinancialManagementIcon;
      case 7: //入金
        return MsximageAsset.assetSvgMsxJucardJcRecordDepositIcon;
      case 8:
        return MsximageAsset.assetSvgMsxJucardJcRecordSellIcon;
      case 11:
        return MsximageAsset.assetSvgMsxJucardJcRecordRefundIcon;
      default:
        return MsximageAsset.assetSvgMsxJucardJcRecordCommonIcon;
    }
    // switch (subTxType) {
    //   case 101:
    //   case 202:
    //   case 901:
    //   case 902:
    //   case 1001:
    //   case 1002:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordReceiptIcon;
    //   case 301:
    //   case 302:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordTransferIcon;
    //   case 401:
    //   case 402:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon;
    //   case 501:
    //   case 502:
    //   case 601:
    //   case 602:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordFinancialManagementIcon;
    //   case 701:
    //   case 702:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordDepositIcon;
    //   case 801:
    //   case 802:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordSellIcon;
    //   case 1101:
    //   case 1102:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordRefundIcon;
    //   default:
    //     return MsximageAsset.assetSvgMsxJucardJcRecordCommonIcon;
    // }
  }

  @override
  Widget build(BuildContext context) {
    final leftTitle = orderModel.txType == 1
        ? context.l10n().msx_pay_pay
        : context.l10n().msx_pay_receipt;
    String rightTitle = _getRightTitle(context, orderModel);

    var isLeftDisplayOneLine = leftTitle.length <= transferTitle1LineStrLength;
    var isRightDisplayOneLine =
        rightTitle.length <= transferTitle1LineStrLength;

    if (!isRightDisplayOneLine || !isLeftDisplayOneLine) {
      isLeftDisplayOneLine = isRightDisplayOneLine = false;
    }

    String leftTitleOne = '';
    String leftTitleTwo = '';
    String rightTitleOne = '';
    String rightTitleTwo = '';
    if (!isLeftDisplayOneLine) {
      // final leftTitles =
      //     _getTransactionDirectionTextFowTwoLine(context, orderModel, userID);
      leftTitleOne = leftTitle;
      leftTitleTwo = '';
      if (isRightDisplayOneLine) {
        rightTitleOne = rightTitle;
        rightTitleTwo = '';
      }
    }

    if (!isRightDisplayOneLine) {
      if (orderModel.txType == 2) {
        rightTitleOne =
            '${orderModel.amount == null ? '' : '+'}${orderModel.amount ?? '--'}';
      } else {
        rightTitleOne =
            '${orderModel.amount == null ? '' : '-'}${orderModel.amount ?? '--'}';
      }
      rightTitleTwo = orderModel.currency?.toUpperCase() ?? '';
    }

    final time = orderModel.createTime != null
        ? orderModel.createTime!.formatAsDateTime()
        : '';

    return Container(
      height: isLeftDisplayOneLine ? 76.5 : 76.5 + 20 + 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 第一行：付款 和 金额
          const SizedBox(
            height: 16,
          ),
          Row(
            children: [
              Container(
                  width: MSXUIConstants.px_24,
                  height: MSXUIConstants.px_24,
                  child: SvgPicture.asset(
                    context.assetNoDark(getFoundTypeIcon(orderModel)),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  )),
              const SizedBox(
                width: MSXUIConstants.px_16,
              ),
              Expanded(
                  child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: isLeftDisplayOneLine
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  leftTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.font14().copyWith(
                                        height: 1.42857,
                                        fontWeight: MSXFontWeightXT.medium,
                                        color: context.cvColors().textFirst,
                                      ),
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      leftTitleOne,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.font14().copyWith(
                                            height: 1.42857,
                                            fontWeight: MSXFontWeightXT.medium,
                                            color:
                                                context.cvColors().textFirst,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      leftTitleTwo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.font14().copyWith(
                                            height: 1.42857,
                                            fontWeight: MSXFontWeightXT.medium,
                                            color:
                                                context.cvColors().textFirst,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      Expanded(
                        child: isRightDisplayOneLine
                            ? Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  rightTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.font14().copyWith(
                                      height: 1.42857,
                                      fontWeight: MSXFontWeightXT.medium,
                                      color: context.cvColors().textFirst),
                                ),
                              )
                            : Column(
                                children: [
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      rightTitleOne,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.font14().copyWith(
                                          height: 1.42857,
                                          fontWeight: MSXFontWeightXT.medium,
                                          color:
                                              context.cvColors().textFirst),
                                    ),
                                  ),
                                  const SizedBox(
                                    height: 3,
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      rightTitleTwo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.font14().copyWith(
                                          height: 1.42857,
                                          fontWeight: MSXFontWeightXT.medium,
                                          color:
                                              context.cvColors().textFirst),
                                    ),
                                  )
                                ],
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 第二行：时间 和 状态
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(time,
                                style: context.font12().copyWith(
                                      color: context.cvColors().textThird,
                                      height: 1.33333,
                                    ))),
                      ),
                      Expanded(
                        child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                                _handleOrderStatus(
                                    context, orderModel.state ?? ''),
                                style: context.font12().copyWith(
                                      color: _handleOrderStatusColor(
                                          context, orderModel.state ?? ''),
                                      height: 1.33333,
                                    ))),
                      ),
                    ],
                  ),
                ],
              ))
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          const MSXCommonDividerLine()
        ],
      ),
    );
  }
}

String _getRightTitle(
  BuildContext context,
  MSXPayPaymentOrderModel orderModel,
) {
  if (orderModel.txType == 2) {
    return '${orderModel.amount == null ? '' : '+'}${orderModel.amount ?? '--'} ${orderModel.currency ?? ''}';
  } else {
    return '${orderModel.amount == null ? '' : '-'}${orderModel.amount ?? '--'} ${orderModel.currency ?? ''}';
  }
}

String _handleOrderStatus(BuildContext context, String status) {
  switch (status.toUpperCase()) {
    case "PENDING":
      return context.l10n().msx_pay_order_status_pending;
    case "PROCESSING":
      return context.l10n().msx_pay_order_status_transfer;
    case "EXPIRE":
      return context.l10n().msx_pay_order_status_expire;
    case "SUCCESS":
      return context.l10n().msx_pay_success;
    case "FAIL":
      return context.l10n().msx_pay_order_status_failed;
    default:
      return '';
  }
}

Color _handleOrderStatusColor(BuildContext context, String status) {
  switch (status.toUpperCase()) {
    case "PENDING":
      return context.cvColors().textSecond;
    case "PROCESSING":
      return context.cvColors().textSecond;
    case "EXPIRE":
      return context.cvColors().textError;
    case "FAIL":
      return context.cvColors().textError;
    case "SUCCESS":
      return context.cvColors().textThird;
    default:
      return context.cvColors().textThird;
  }
}

class MSX_TextLineCalculator {
  final double maxWidth;
  final TextStyle style;

  late final int maxCharsPerLine;

  MSX_TextLineCalculator({
    required this.maxWidth,
    required this.style,
  }) {
    maxCharsPerLine = _calculateMaxCharsPerLine();
  }

  int _calculateMaxCharsPerLine() {
    const testChar = '汉'; // 用等宽字符测试（适合中英文都可换）
    const maxTestLength = 100;

    for (int i = 1; i < maxTestLength; i++) {
      final testString = testChar * i;
      final textPainter = TextPainter(
        text: TextSpan(text: testString, style: style),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);

      if (textPainter.didExceedMaxLines) {
        return i - 1;
      }
    }

    return maxTestLength;
  }

  bool willTextWrap(String text) {
    return text.characters.length > maxCharsPerLine;
  }
}
