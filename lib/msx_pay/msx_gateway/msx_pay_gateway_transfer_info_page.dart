import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_pay/msx_constants/msx_pay_sub_tx_type.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_widget/msx_pay_transfer_info_row.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';

import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

class MSXPayGatewayTransferInfoPage extends StatefulWidget {
  final MSXPayTransactionRecordInfoArgs? args;

  const MSXPayGatewayTransferInfoPage({Key? key, this.args}) : super(key: key);

  @override
  State<MSXPayGatewayTransferInfoPage> createState() => MSX_JuPayGatewayTransferInfoPageState();
}

class MSX_JuPayGatewayTransferInfoPageState extends State<MSXPayGatewayTransferInfoPage> {
  late MSXPayHomeController payHomeController;
  final networkRepository = MSXPayRepository();
  late MSXPayTransactionModel? _transaction;
  bool _isLoading = true;

  @override
  void initState() {
    _setup();
    super.initState();
  }

  void _setup() {
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }
    _transaction = widget.args?.transaction;
    fetchHistoryDetail();
  }

  void fetchHistoryDetail() async {
    _isLoading = true;
    //is handling update status
    if (_transaction?.id != null || _transaction?.txId != null) {
      final result =
          await networkRepository.fetchAccountFundDetail(_transaction?.id, _transaction?.txId);
      if (result != null) {
        if (widget.args?.transaction != null) widget.args?.transaction.status = result.status;
        _transaction = result;
        // payHomeController.pullDownRequestData();
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double totalWidth = MediaQuery.of(context).size.width - 40 - 10;
    final double rightItemWidth = totalWidth * 0.7;
    final double leftItemWidth = totalWidth * 0.3;

    return Scaffold(
      appBar: MSXJCAppBar(
        title:
            '${_getTransactionDirectionText(context, _transaction ?? MSXPayTransactionModel(), payHomeController.userInfoModel?.userId ?? -1)}${context.l10n().msx_pay_detail}',
        onWillPop: () {
          if (widget.args?.isBackHome ?? false) {
            context.popUntil(MSXPayRouterManifest.msxPayHome);
            return false;
          }
          return true;
        },
      ),
      body: _isLoading
          ? const MSX_TransactionDetailShimmer()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(
                  height: 40,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  child: AutoSizeText(
                    '${_getFormattedAmount(_transaction, payHomeController.userInfoModel?.userId ?? -1)} ${_transaction?.currency?.toUpperCase() ?? ''}',
                    style: context.cvColors().textFirst.s32W600,
                    maxLines: 1,
                    maxFontSize: 32,
                  ),
                ),
                const SizedBox(height: 8),
                _getTransferStatus(_transaction?.status),
                const SizedBox(height: 32),
                const MSXCommonDividerLine(),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16),
                  child: Column(
                    children: [
                      MSXPayTransferInfoRow(
                          label: context.l10n().msx_pay_type,
                          value: _getTxTypeDisplay(context, _transaction),
                          leftWidth: leftItemWidth,
                          rightWidth: rightItemWidth),
                      const SizedBox(height: 16),
                      MSXPayTransferInfoRow(
                          label: _transaction?.txType == 11
                              ? context.l10n().msx_pay_refund_time
                              : context.l10n().msx_pay_pay_create_time,
                          value: _transaction?.createTime?.formatAsDateTime() ?? '--',
                          leftWidth: leftItemWidth,
                          rightWidth: rightItemWidth),
                      _transaction?.txType != 11
                          ? Container(
                              margin: const EdgeInsets.only(top: 16),
                              child: MSXPayTransferInfoRow(
                                  label: _transaction?.subTxType == MSXPaySubTxType.qrPayPay
                                      ? context.l10n().msx_pay_pay_time
                                      : context.l10n().msx_pay_receipt_time,
                                  value: _transaction?.completeTime?.formatAsDateTime() ?? '--',
                                  leftWidth: leftItemWidth,
                                  rightWidth: rightItemWidth),
                            )
                          : Container(),
                      const SizedBox(height: 16),
                      MSXPayTransferInfoRow(
                          label: context.l10n().msx_pay_order_no,
                          value: _transaction?.txId ?? '',
                          leftWidth: leftItemWidth,
                          rightWidth: rightItemWidth),
                      const SizedBox(height: 16),
                      MSXPayTransferInfoRow(
                          label: context.l10n().msx_pay_merchant_order_no,
                          value: _transaction?.merchantOrderNo ?? '',
                          leftWidth: leftItemWidth,
                          rightWidth: rightItemWidth),
                      const SizedBox(height: 16),
                      (_transaction != null && _transaction!.remark.isNotNullOrEmpty)
                          ? MSXPayTransferInfoRow(
                              label: context.l10n().msx_pay_remark,
                              value: _transaction?.remark ?? '',
                              leftWidth: leftItemWidth,
                              rightWidth: rightItemWidth)
                          : Container()
                    ],
                  ),
                )
              ],
            ),
    );
  }

  Widget _getTransferStatus(int? status) {
    // "status": 2,// 状态：1-处理中 2-成功 3-失败 4-已撤销
    switch (status) {
      case 1:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayProcesss),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text('${context.l10n().msx_pay_processing}...',
                style: context.cvColors().textFirst.s14W500)
          ],
        );
      case 2:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupaySuccess, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().msx_pay_success, style: context.cvColors().textSuccess.s14W500)
          ],
        );
      case 3:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayFail, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().msx_pay_fail, style: context.cvColors().textError.s14W500)
          ],
        );
      default:
        return Container();
    }
  }
}

String _getTxTypeDisplay(BuildContext context, MSXPayTransactionModel? tx) {
  switch (tx?.subTxType) {
    case MSXPaySubTxType.qrPayReceive:
      return context.l10n().msx_pay_receipt;
    case MSXPaySubTxType.qrPayPay:
      return context.l10n().msx_pay_pay;
    case MSXPaySubTxType.refundPay:
      return context.l10n().msx_pay_refund;
    case MSXPaySubTxType.refundReceive:
      return context.l10n().msx_pay_refund;
    default:
      return '';
  }
}

String _getTransactionDirectionText(
    BuildContext context, MSXPayTransactionModel tx, int currentUserId) {
  switch (tx.subTxType) {
    case MSXPaySubTxType.qrPayPay:
      return context.l10n().msx_pay_pay;
    case MSXPaySubTxType.qrPayReceive:
      return context.l10n().msx_pay_receipt;
    case MSXPaySubTxType.refundPay:
      return context.l10n().msx_pay_refund;
    case MSXPaySubTxType.refundReceive:
      return context.l10n().msx_pay_refund;
    default:
      return '';
  }
}

class MSXItemRowText extends StatelessWidget {
  final String leftText;
  final String rightText;
  final double removedSpace;

  MSXItemRowText({
    Key? key,
    required this.leftText,
    required this.rightText,
    this.removedSpace = 80,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // 计算宽度
    final double totalWidth = MediaQuery.of(context).size.width - removedSpace;
    final double itemWidth = totalWidth * 0.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0), // 左右 40，共减 80
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
        children: [
          SizedBox(
            width: itemWidth,
            child: Text(
              leftText,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textSecond, fontWeight: FontWeight.w400),
              softWrap: true,
            ),
          ),
          const SizedBox(width: 10), // 中间留点间距
          SizedBox(
            width: itemWidth,
            child: Text(
              textAlign: TextAlign.end,
              rightText,
              style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500,
                  ),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}

class MSX_TransactionDetailShimmer extends StatelessWidget {
  const MSX_TransactionDetailShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    const padding = 16.0;

    Widget shimmerBox({double height = 16, double width = 100, BorderRadius? radius}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          borderRadius: radius ?? BorderRadius.circular(4),
        ),
      ).intoShimmer(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 40),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              shimmerBox(height: 31, width: 200),
              const SizedBox(width: 8),
              shimmerBox(height: 31, width: 60),
            ],
          ),
        ),
        const SizedBox(height: 14),
        shimmerBox(height: 13, width: 120),
        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 15),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: padding),
          child: Column(
            children: [
              const SizedBox(height: 12),
              ...List.generate(5, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      shimmerBox(width: 80),
                      shimmerBox(width: screenWidth - 2 * padding - 100),
                    ],
                  ),
                );
              }),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  shimmerBox(width: 80),
                  Row(
                    children: [
                      shimmerBox(width: screenWidth - 2 * padding - 100 - 26),
                      const SizedBox(width: 10),
                      shimmerBox(width: 16, height: 16, radius: BorderRadius.circular(4)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _getFormattedAmount(MSXPayTransactionModel? tx, int currentUserId) {
  if (tx?.fundFlow == null) {
    return tx?.amountStr ?? '--';
  }
  return '${(tx?.fundFlow ?? 0) < 0 ? '-' : '+'}${tx?.amountStr ?? '--'}';
}
