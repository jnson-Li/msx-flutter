import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';

class MSXPayTransferRecordInfoPage extends StatefulWidget {
  final MSXPayTransactionRecordInfoArgs? args;

  const MSXPayTransferRecordInfoPage({Key? key, this.args}) : super(key: key);

  @override
  State<MSXPayTransferRecordInfoPage> createState() => MSX_JuPayTransferRecordInfoPageState();
}

class MSX_JuPayTransferRecordInfoPageState extends State<MSXPayTransferRecordInfoPage> {
  late MSXPayHomeController payHomeController;
  final networkRepository = MSXPayRepository();
  late MSXPayTransactionModel? _transaction;
  String _oneTitle = '';
  String _recipientTitle = '';
  String _oneSubTitleNickName = '';
  String _oneSubTitleUid = '';
  bool _isLoading = true;

  @override
  void initState() {
    _setup();
    super.initState();
    _transaction = widget.args?.transaction;
    if (_transaction?.status == 1) {
      fetchHistoryDetail();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _setup() {
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }
  }

  void fetchHistoryDetail() async {
    //is handling update status
    if (_transaction?.txId != null && _transaction?.status == 1) {
      final result = await networkRepository.fetchHistoryDetail(_transaction!.txId!);
      if (result != null) {
        if (widget.args?.transaction != null) widget.args?.transaction.status = result.status;
        _transaction = result;
        payHomeController.pullDownRequestData();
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

    //payer 付款人 payee收款人
    _oneTitle = context.l10n().msx_pay_receiver_info;

    _recipientTitle = ' UID';
    if (_transaction?.txType == 1 || _transaction?.txType == 3) {
      if (payHomeController.userInfoModel?.userId == _transaction?.payeeId) {
        _oneTitle = context.l10n().msx_pay_payer_info;
        _oneSubTitleNickName = _transaction?.payerName ?? '--';
        _oneSubTitleUid = '${_transaction?.payerId ?? '--'}';
      } else {
        _oneTitle = context.l10n().msx_pay_receiver_info;
        _oneSubTitleNickName = _transaction?.payeeName ?? '--';
        _oneSubTitleUid = '${_transaction?.payeeId ?? '--'}';
      }
    }

    if (_transaction?.recipientType == 1) {
      _recipientTitle = context.l10n().msx_pay_email;
      _oneSubTitleUid = _transaction?.recipient ?? '';
    } else if (_transaction?.recipientType == 2) {
      _recipientTitle = context.l10n().msx_pay_phone;
      _oneSubTitleUid = _transaction?.recipient ?? '';
    }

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
                  child: AutoSizeText(
                    "${_getFormattedAmount(_transaction, payHomeController.userInfoModel?.userId ?? -1)} ${_transaction?.currency?.toUpperCase() ?? ''}",
                    style: context.font30().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.bold,
                        fontSize: 44),
                    maxLines: 1,
                    maxFontSize: 44,
                  ),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
                  alignment: Alignment.center,
                ),
                // SizedBox(
                //   //显示不下根据字体缩小
                //   height: 31,
                //   child: Row(
                //       mainAxisAlignment: MainAxisAlignment.center,
                //       children: [
                //         Text(
                //           _getFormattedAmount(_transaction,
                //               payHomeController.userInfoModel?.userId ?? -1),
                //           style: context.font30().copyWith(
                //                 color: context.cvColors().textFirst,
                //                 fontWeight: MSXFontWeightXT.bold,
                //               ),
                //         ),
                //         const SizedBox(width: 8),
                //         SizedBox(
                //           width: 81,
                //           child: Text(
                //             _transaction?.currency?.toUpperCase() ?? '',
                //             style: context.font30().copyWith(
                //                   color: context.cvColors().textFirst,
                //                   fontWeight: MSXFontWeightXT.bold,
                //                 ),
                //           ),
                //         ),
                //       ]),
                // ),
                const SizedBox(height: 8),
                _getTransferStatus(_transaction?.status),
                const SizedBox(height: MSXUIConstants.px_52),
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20),
                  child: Column(
                    children: [
                      Container(
                        height: 36,
                        alignment: Alignment.centerLeft,
                        child: Text(_oneTitle, style: context.cvColors().textFirst.s14W500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().msx_pay_user_nickname,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10), // 中间留点间距
                          SizedBox(
                            width: rightItemWidth,
                            child: Text(
                              textAlign: TextAlign.end,
                              _oneSubTitleNickName,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16), // 中间留点间距
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              _recipientTitle,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10), // 中间留点间距
                          SizedBox(
                            width: rightItemWidth,
                            child: Text(
                              textAlign: TextAlign.end,
                              _oneSubTitleUid,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20), // 中间留点间距
                      const MSXCommonDividerLine(),
                      const SizedBox(
                        height: 12,
                      ),
                      Container(
                        height: 36,
                        alignment: Alignment.centerLeft,
                        child: Text(context.l10n().msx_pay_other,
                            style: context.cvColors().textFirst.s14W500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().msx_pay_type,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10), // 中间留点间距
                          SizedBox(
                            width: rightItemWidth,
                            child: Text(
                              textAlign: TextAlign.end,
                              '${_getTransactionDirectionText(context, _transaction ?? MSXPayTransactionModel(), payHomeController.userInfoModel?.userId ?? -1)}',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().msx_pay_date,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: rightItemWidth,
                            child: Text(
                              textAlign: TextAlign.end,
                              '${_transaction?.createTime?.formatAsDateTime()}',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().msx_pay_form_order_no,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: rightItemWidth - 26,
                            child: Text(
                              textAlign: TextAlign.end,
                              '${_transaction?.txId}',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: _transaction?.txId ?? ''));
                                XCMToast.success(context.l10n().copy_success);
                                // childClickCallBack?.call();
                              },
                              child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxUserCopyIcon, noDark: true),
                                  width: 16,
                                  height: 16,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcIn,
                                  )))
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().msx_pay_crypto_payment,
                              style: context.font14().copyWith(
                                  color: context.cvColors().textSecond,
                                  fontWeight: FontWeight.w400),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: rightItemWidth,
                            child: Text(
                              textAlign: TextAlign.end,
                              '${_transaction?.amountStr} ${_transaction?.currency}',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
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
              context.assetNoDark(MsximageAsset.assetSvgMsxJupayProcesss),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text('${context.l10n().msx_pay_processing}...',
                style: context.font14().copyWith(
                      color: context.cvColors().textFirst,
                    ))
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
            Text(context.l10n().msx_pay_success,
                style: context.font14().copyWith(
                      color: context.cvColors().textSuccess,
                    ))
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
            Text(context.l10n().msx_pay_fail,
                style: context.font14().copyWith(
                      color: context.cvColors().textError,
                    ))
          ],
        );
      default:
        return Container();
    }
  }

  Widget _itemRow({
    required String title,
    required String titleValue,
    String? rightIcon,
    VoidCallback? childClickCallBack,
    VoidCallback? itemClickCallBack,
  }) {
    return InkWell(
      onTap: itemClickCallBack,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 0),
        child: Row(
          children: [
            // 左侧文字
            Text(
              title,
              style: context.font14().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: FontWeight.w400,
                  ),
            ),
            const SizedBox(width: 10),
            // 右侧文字 + 可选图标
            Expanded(
                child: Text(
              titleValue,
              style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500,
                  ),
            )),
            if (rightIcon != null) ...[
              const SizedBox(width: 6),
              SvgPicture.asset(
                context.asset(rightIcon),
                width: 16,
                height: 16,
              ),
            ]
          ],
        ),
      ),
    );
  }

// String _getTxTypeText(int? txType) {
//   switch (txType) {
//     case 1:
//       return context.l10n().jupay_scan_pay;
//     case 2:
//       return context.l10n().jupay_scan_receive;
//     case 3:
//       return context.l10n().jupay_transfer;
//     case 4:
//       return context.l10n().jupay_recharge;
//     case 5:
//       return context.l10n().jupay_finance_purchase;
//     case 6:
//       return context.l10n().jupay_finance_redeem;
//     default:
//       return context.l10n().jupay_transaction;
//   }
// }
}

String _getTransactionDirectionText(
    BuildContext context, MSXPayTransactionModel tx, int currentUserId) {
  //payer 付款人 payee收款人
  final isCurrentUserPayer = tx.payerId == currentUserId;
  final isCurrentUserPayee = tx.payeeId == currentUserId;

  switch (tx.txType) {
    case 1: // 扫码付款
      return isCurrentUserPayer ? context.l10n().msx_pay_pay : context.l10n().msx_pay_receipt;

    case 2: // 扫码收款
      return isCurrentUserPayee ? context.l10n().msx_pay_receipt : context.l10n().msx_pay_pay;

    case 3: // 转账
      return isCurrentUserPayer ? context.l10n().msx_pay_transfer : context.l10n().msx_pay_transfer;

    case 4: // 充值
      return '';

    case 5: // 理财申购
      return '';

    case 6: // 理财赎回
      return '';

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
    const padding = 20.0;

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
              shimmerBox(height: 30, width: 200),
              const SizedBox(width: 8),
              shimmerBox(height: 30, width: 60),
            ],
          ),
        ),
        const SizedBox(height: 12),
        shimmerBox(height: 20, width: 120),
        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: padding),
          child: Column(
            children: [
              shimmerBox(height: 20, width: 120),
              const SizedBox(height: 12),
              ...List.generate(6, (index) {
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
  if (tx == null) {
    return '';
  }
  final amountStr = tx.amountStr;
  final isIn = () {
    switch (tx.txType) {
      case 1: // 扫码付款
      case 3: // 转账
        return tx.payeeId == currentUserId;

      case 2: // 扫码收款
        return tx.payeeId == currentUserId;

      case 4: // 充值
      case 6: // 理财赎回
        return true;

      case 5: // 理财申购
        return false;

      default:
        return false;
    }
  }();

  return '${isIn ? '+' : '-'}$amountStr';
}
