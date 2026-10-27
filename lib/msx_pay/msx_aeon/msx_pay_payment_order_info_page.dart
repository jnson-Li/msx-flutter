import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_payment_order_detail_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

class MSXPayPaymentOrderInfoArgs {
  final MSXPayPaymentOrderModel? orderModel;

  final MSXPayTransactionModel? transactionModel;
  final bool? isBackHome;

  MSXPayPaymentOrderInfoArgs({
    this.orderModel,
    this.transactionModel,
    this.isBackHome,
  });
}

class MSXPayPaymentOrderInfoPage extends StatefulWidget {
  final MSXPayPaymentOrderInfoArgs? args;

  const MSXPayPaymentOrderInfoPage({Key? key, this.args}) : super(key: key);

  @override
  State<MSXPayPaymentOrderInfoPage> createState() =>
      MSX_JuPayPaymentOrderInfoPageState();
}

class MSX_JuPayPaymentOrderInfoPageState extends State<MSXPayPaymentOrderInfoPage> {
  late MSXPayHomeController payHomeController;
  final networkRepository = MSXPayRepository();
  late MSXPayPaymentOrderModel? _orderModel;
  MSXPayPaymentOrderDetailModel? _orderDetailModel;
  bool _isLoading = true;
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    _setup();
    super.initState();
    _orderModel = widget.args?.orderModel;
    if (_orderModel == null) {
      final tx = widget.args?.transactionModel;
      //network request
      if (tx != null && tx.txId != null) {
        fetchOrderDetailByTxId(tx.txId!);
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      fetchOrderDetailByOrderNo(_orderModel?.orderNo ?? '');
    }
  }

  @override
  void dispose() {
    _sub?.cancel(); // 这里销毁
    _sub = null;
    super.dispose();
  }

  void _setup() {
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }
  }

  void fetchOrderDetailByOrderNo(String orderNo) async {
    //is handling update status
    try {
      final result = await networkRepository.getPaymentOrderInfo(orderNo);
      _orderDetailModel = result;
    } catch (e) {}

    setState(() {
      _isLoading = false;
    });
  }

  void fetchOrderDetailByTxId(String txId) async {
    try {
      final result = await networkRepository.getPaymentOrderInfoByTxId(txId);
      _orderDetailModel = result;
    } catch (e) {}

    setState(() {
      _isLoading = false;
    });
  }

  //
  // if (_transaction?.txId != null && _transaction?.status == 1) {
  //   final result =
  //       await networkRepository.fetchHistoryDetail(_transaction!.txId!);
  //   if (result != null) {
  //     if (widget.args?.transaction != null)
  //       widget.args?.transaction.status = result.status;
  //     _transaction = result;
  //     payHomeController.pullDownRequestData();
  //   }
  //   setState(() {
  //     _isLoading = false;
  //   });
  // }
  // }

  @override
  Widget build(BuildContext context) {
    final double totalWidth = MediaQuery.of(context).size.width - 40 - 10;
    final double rightItemWidth = totalWidth * 0.7;
    final double leftItemWidth = totalWidth * 0.3;

    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().jupay_order_record_info,
        onWillPop: () {
          if (widget.args?.isBackHome ?? false) {
            context.popUntil(MSXPayRouterManifest.juPayHome);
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
                    _getFormattedAmount(_orderDetailModel,
                        payHomeController.userInfoModel?.userId ?? -1),
                    style: context.font32().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    minFontSize: 15,
                    maxFontSize: 32,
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
                //           _getFormattedAmount(_orderDetailModel,
                //               payHomeController.userInfoModel?.userId ?? -1),
                //           style: context.font30().copyWith(
                //                 color: context.cvColors().textFirst,
                //                 fontWeight: MSXFontWeightXT.bold,
                //               ),
                //         ),
                //       ]),
                // ),
                const SizedBox(height: 14),
                _getOrderStatu(context, _orderDetailModel),
                const SizedBox(height: MSXUIConstants.px_52),
                Padding(
                  padding: const EdgeInsets.only(left: MSXUIConstants.px_20, right: MSXUIConstants.px_20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment:
                            CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().jupay_order_id,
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
                              '${_orderDetailModel?.orderNo ?? ''}',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(
                                    text:
                                        _orderDetailModel?.orderNo.toString() ??
                                            ''));
                                XCMToast.success(context.l10n().copy_success);
                                // childClickCallBack?.call();
                              },
                              child: SvgPicture.asset(
                                  context.asset(
                                      MsximageAsset.assetSvgMsxUserCopyIcon,
                                      noDark: true),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().jupay_type,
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
                              _getOrderPaymentTypeName(
                                  context, _orderDetailModel),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              _getOrderPaymentPayerOrPayeeLeft(
                                  context, _orderDetailModel),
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
                              _getOrderPaymentPayerOrPayeeRight(
                                  context, _orderDetailModel),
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
                        crossAxisAlignment:
                            CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().ju_pay_trade_cost,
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
                              '${_orderDetailModel?.exchangeRate?.isNotNullOrEmpty == true ? '1USDT ≈ ${_orderDetailModel?.exchangeRate}${_orderDetailModel?.fiat ?? ''}' : '--'}',
                              textAlign: TextAlign.end,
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().jupay_create_time,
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
                              '${_orderDetailModel?.createTime?.formatAsDateTimeOrNull ?? ''}',
                              textAlign: TextAlign.end,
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
                        crossAxisAlignment:
                            CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().jupay_complete_time,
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
                              '${_orderDetailModel?.completeTime?.formatAsDateTimeOrNull ?? '--'}',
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

  String _getOrderPaymentTypeName(
      BuildContext context, MSXPayPaymentOrderDetailModel? orderDetailModel) {
    if (orderDetailModel == null || orderDetailModel.txType == null) return '';
    return orderDetailModel.txType == 1
        ? context.l10n().jupay_pay
        : context.l10n().jupay_receipt;
  }

  String _getOrderPaymentPayerOrPayeeLeft(
      BuildContext context, MSXPayPaymentOrderDetailModel? orderDetailModel) {
    if (orderDetailModel == null || orderDetailModel.txType == null) return '';
    return orderDetailModel.txType == 1
        ? context.l10n().ju_pay_receiver_info
        : context.l10n().ju_pay_payer_info;
  }

  String _getOrderPaymentPayerOrPayeeRight(
      BuildContext context, MSXPayPaymentOrderDetailModel? orderDetailModel) {
    if (orderDetailModel == null || orderDetailModel.txType == null) return '';
    return orderDetailModel.txType == 1
        ? orderDetailModel.payeeName ?? ''
        : orderDetailModel.payerName ?? '';
  }

  String _getOrderPayMethod(BuildContext context, MSXPayOrderModel? orderModel) {
    if (orderModel == null) return '';
    final type = orderModel.payMethod?.type;
    if (type.equalsIgnoreCase('bank')) {
      return '${context.l10n().jupay_savo_debit_card} (${_last4(orderModel.payMethod?.account)})';
    }
    return '';
  }

  String _last4(String? value) {
    if (value == null) return '';
    if (value.length <= 4) {
      return value;
    }
    return value.substring(value.length - 4);
  }

  Widget _getOrderStatu(
      BuildContext context, MSXPayPaymentOrderDetailModel? orderModel) {
    // "status": 2,// 状态：1-处理中 2-成功 3-失败 4-已撤销
    if (orderModel == null) return Container();

    switch (orderModel.state?.toUpperCase()) {
      case "PENDING": //未支付 有时间显示
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayProcesss),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(
              '${context.l10n().jupay_order_status_pending}',
              style: context.cvColors().textSecond.s14W500,
            )
          ],
        );
        ;
      case "PROCESSING": //处理中
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayProcesss),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().jupay_order_status_transfer,
                style: context.cvColors().textSecond.s14W500)
          ],
        );
      case "EXPIRE":
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayFail, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().jupay_order_status_expire,
                style: context.cvColors().textError.s14W500)
          ],
        );
      case "SUCCESS":
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupaySuccess, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().jupay_success,
                style: context.cvColors().textSuccess.s14W500)
          ],
        );
      case "FAIL":
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayFail, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(height: 8),
            Text(context.l10n().jupay_order_status_failed,
                style: context.cvColors().textError.s14W500)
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
}

String _formatFiatPerCrypto(String? fiatAmount, String? cryptoAmount) {
  try {
    final fiat = double.tryParse(fiatAmount ?? '');
    final crypto = double.tryParse(cryptoAmount ?? '');
    if (fiat == null || crypto == null || crypto == 0) return '0.00';
    final result = fiat / crypto;
    // 将结果保留4位小数后上取整
    final resultWithFourDecimals = (result * 10000).ceilToDouble() / 10000;
    // 格式化为4位小数
    return resultWithFourDecimals.toStringAsFixed(4);
  } catch (e) {
    return '0.00';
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
              style: context.font14().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400),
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

    Widget shimmerBox(
        {double height = 16, double width = 100, BorderRadius? radius}) {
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
        const SizedBox(height: 18),
        const Divider(),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: padding),
          child: Column(
            children: [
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
                      shimmerBox(
                          width: 16,
                          height: 16,
                          radius: BorderRadius.circular(4)),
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

String _getFormattedAmount(
    MSXPayPaymentOrderDetailModel? orderModel, int currentUserId) {
  if (orderModel == null) return '--';
  if (orderModel.txType == 2) {
    return '${orderModel.totalCost == null ? '' : '+'}${orderModel.totalCost ?? '--'} ${orderModel.crypto ?? ''}';
  } else {
    return '${orderModel.totalCost == null ? '' : '-'}${orderModel.totalCost ?? '--'} ${orderModel.crypto ?? ''}';
  }
}
