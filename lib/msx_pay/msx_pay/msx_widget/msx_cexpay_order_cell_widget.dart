import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';

class MSXPayOrderCellWidget extends StatelessWidget {
  final MSXPayOrderModel orderModel;
  final int userID;
  final int transferTitle1LineStrLength;
  final int? subTxType;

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

  const MSXPayOrderCellWidget(
      {super.key,
      required this.orderModel,
      required this.userID,
      required this.transferTitle1LineStrLength,
      this.subTxType});

  @override
  Widget build(BuildContext context) {
    final leftTitle = orderModel.tradeType?.toLowerCase() == 'sell'
        ? context.l10n().msx_pay_remiitance
        : context.l10n().msx_pay_remittance;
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
      if (orderModel.tradeType.equalsIgnoreCase('buy')) {
        rightTitleOne =
            '${orderModel.cryptoAmount == null ? '' : '+'}${orderModel.cryptoAmount ?? '--'}';
      } else {
        rightTitleOne =
            '${orderModel.cryptoAmount == null ? '' : '-'}${orderModel.cryptoAmount ?? '--'}';
      }
      rightTitleTwo = orderModel.crypto?.toUpperCase() ?? '';
    }

    final time = orderModel.createTime != null
        ? orderModel.createTime!.formatAsDateTime()
        : '';

    String getFoundTypeIcon() {
      // switch (txType) {
      //   case 1: // 扫码付款
      //   case 3: // 转账
      //     return MsximageAsset.assetSvgMsxJucardJcRecordTransferIcon;
      //   case 2: // 扫码收款
      //     return MsximageAsset.assetSvgMsxJucardJcRecordReceiptIcon;
      //   case 4: // 充值
      //   case 6: // 理财赎回
      //     return MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon;
      //   case 5: // 理财申购
      //     return MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon;
      //   case 7: //入金
      //     return MsximageAsset.assetSvgMsxJucardJcRecordDepositIcon;
      //   default:
      //     return MsximageAsset.assetSvgMsxJucardJcRecordRechargeIcon;
      // }
      switch (subTxType) {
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
                    context.assetNoDark(getFoundTypeIcon()),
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
                                      '${rightTitleOne} ${rightTitleTwo}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.font14().copyWith(
                                          height: 1.42857,
                                          fontWeight: MSXFontWeightXT.medium,
                                          color:
                                              context.cvColors().textFirst),
                                    ),
                                  ),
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
                                    context,
                                    orderModel.status ?? '',
                                    orderModel.tradeType ?? 'buy'),
                                style: context.font12().copyWith(
                                      color: _handleOrderStatusColor(
                                          context, orderModel.status ?? ''),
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
  MSXPayOrderModel orderModel,
) {
  if (orderModel.tradeType.equalsIgnoreCase('buy')) {
    return '${orderModel.cryptoAmount == null ? '' : '+'}${orderModel.cryptoAmount ?? '--'} ${orderModel.crypto ?? ''}';
  } else {
    return '${orderModel.cryptoAmount == null ? '' : '-'}${orderModel.cryptoAmount ?? '--'} ${orderModel.crypto ?? ''}';
  }
}

String _handleOrderStatus(
    BuildContext context, String status, String tradeType) {
  switch (status.toUpperCase()) {
    case REVIEW:
      return context.l10n().msx_pay_remittance_review;
    case CANCELED:
      return context.l10n().msx_pay_order_status_expire;
    case "PENDING":
      return context.l10n().msx_pay_order_status_pending;
    case "TRANSFER":
      if (tradeType.toLowerCase() == 'buy') {
        return context.l10n().msx_pay_order_status_transfer;
      } else {
        return context.l10n().msx_pay_order_status_pending;
      }
    case "EXPIRE":
      return context.l10n().msx_pay_order_status_expire;
    case "COMPLETED":
      return context.l10n().msx_pay_order_status_completed;
    case "FAILED":
      return context.l10n().msx_pay_order_status_failed;
    default:
      return '';
  }
}

Color _handleOrderStatusColor(BuildContext context, String status) {
  switch (status.toUpperCase()) {
    case REVIEW:
      return context.cvColors().textSecond;
    case "PENDING":
      return context.cvColors().textSecond;
    case "TRANSFER":
      return context.cvColors().textSecond;
    case CANCELED:
      return context.cvColors().textError;
    case "EXPIRE":
      return context.cvColors().textError;
    case "FAILED":
      return context.cvColors().textError;
    case "COMPLETED":
      return context.cvColors().textThird;
    default:
      return context.cvColors().textThird;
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
