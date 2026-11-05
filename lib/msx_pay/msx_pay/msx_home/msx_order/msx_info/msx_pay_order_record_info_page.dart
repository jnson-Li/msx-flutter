import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_transaction.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_tool.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXPayOrderRecordInfoPage extends StatefulWidget {
  final MSXPayOrderRecordInfoArgs? args;

  const MSXPayOrderRecordInfoPage({Key? key, this.args}) : super(key: key);

  @override
  State<MSXPayOrderRecordInfoPage> createState() => MSX_JuPayOrderRecordInfoPage();
}

class MSX_JuPayOrderRecordInfoPage extends State<MSXPayOrderRecordInfoPage> {
  late MSXPayHomeController payHomeController;
  final networkRepository = MSXPayRepository();
  late MSXPayOrderModel? _orderModel;
  bool _isLoading = true;
  String _expireTimeStr = '';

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
        fetchOrderDetailByTxId(tx.txId!,
            usePostMethod:
                tx.channelCode == MSXPayKrwRepository.CHANNEL_CODE_CV ||
                    tx.channelCode ==
                        MSXPayKrwRepository.CHANNEL_CODE_ALCHEMY_INDIA);
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } else if (_orderModel?.status?.toUpperCase() != 'COMPLETED') {
      fetchOrderDetail();
    } else {
      setState(() {
        _isLoading = false;
      });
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

  void fetchOrderDetailByTxId(String txId, {bool? usePostMethod}) async {
    //is handling update status
    try {
      final result = await networkRepository.getFiatOrderInfoByTxId(txId,
          usePostMethod: usePostMethod);
      _orderModel = result;
    } catch (e) {}

    setState(() {
      _isLoading = false;
    });
  }

  void fetchOrderDetail() async {
    //is handling update status
    _expireTimeStr = '';
    _sub?.cancel();

    if (_orderModel?.orderId != null) {
      ///越南入金渠道需要改成post请求
      final result = await networkRepository.getFiatOrderInfo(
          _orderModel?.orderId ?? '',
          usePostMethod:
          _orderModel?.channelCode ==
                  MSXPayKrwRepository.CHANNEL_CODE_CV ||
              _orderModel?.channelCode == MSXPayKrwRepository.CHANNEL_CODE_ALCHEMY_INDIA,
          txId: _orderModel?.txId);
      if (result != null) {
        if (widget.args?.orderModel != null)
          //更改 值
          // widget.args?.orderModel.status = result.status;
          _orderModel?.updateFrom(result);
      }
      try {
        if (_orderModel?.expireTime != null && _orderModel!.expireTime! > 0) {
          _expireTimeStr = _orderModel!.countDown.formatHHss();
          _sub = MSXTimeTool.countdown(
              seconds: _orderModel?.countDown ?? 0,
              onFinished: () {
                fetchOrderDetail();
              }).listen((time) {
            setState(() {
              _expireTimeStr = time;
            });
          });
        }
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
  }

  @override
  Widget build(BuildContext context) {
    final double totalWidth = MediaQuery.of(context).size.width - 40 - 10;
    final double rightItemWidth = totalWidth * 0.7;
    final double leftItemWidth = totalWidth * 0.3;

    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_order_record_info,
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
                    _getFormattedAmount(_orderModel,
                        payHomeController.userInfoModel?.userId ?? -1),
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
                const SizedBox(height: MSXUIConstants.px_8),
                _getOrderStatu(context, _orderModel),
                const SizedBox(height: MSXUIConstants.px_52),
                Expanded(child: Padding(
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
                              context.l10n().msx_pay_order_id,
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
                              '${_orderModel?.orderId ?? ''}',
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
                                    _orderModel?.orderId.toString() ?? ''));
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
                              context.l10n().msx_pay_payment_amount,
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
                              '${_orderModel?.fiatAmount ?? '--'} ${_orderModel?.fiat ?? '--'}',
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
                              context.l10n().msx_pay_payment_method,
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
                              _getOrderPayMethod(context, _orderModel),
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
                              context.l10n().msx_pay_exchange_rate,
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
                              _getCryptoFiatRateText(_orderModel),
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
                      if (_orderModel?.channelCode !=
                              MSXPayKrwRepository.CHANNEL_CODE_CV &&
                          _orderModel?.channelCode !=
                              MSXPayKrwRepository.CHANNEL_CODE_ALCHEMY_INDIA)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start, // 支持多行文本顶部对齐
                          children: [
                            SizedBox(
                              width: leftItemWidth,
                              child: Text(
                                context.l10n().msx_pay_channel_fee,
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
                                '${_orderModel?.fee ?? '--'}${_orderModel?.crypto == null ? '' : ' ${_orderModel?.crypto}'}',
                                style: context.font14().copyWith(
                                    color: context.cvColors().textFirst,
                                    fontWeight: FontWeight.w500),
                                softWrap: true,
                              ),
                            ),
                          ],
                        ),
                      if (_orderModel?.channelCode !=
                              MSXPayKrwRepository.CHANNEL_CODE_CV &&
                          _orderModel?.channelCode !=
                              MSXPayKrwRepository.CHANNEL_CODE_ALCHEMY_INDIA)
                        const SizedBox(height: 16), // 中间留点间距

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment:
                        CrossAxisAlignment.start, // 支持多行文本顶部对齐
                        children: [
                          SizedBox(
                            width: leftItemWidth,
                            child: Text(
                              context.l10n().msx_pay_channel,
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
                              '${_orderModel?.channel ?? '--'}',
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
                              context.l10n().msx_pay_create_time,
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
                              '${_orderModel?.createTime?.formatAsDateTime() ?? '--'}',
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
                              context.l10n().msx_pay_complete_time,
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
                              '${_orderModel?.completeTime?.formatAsDateTime() ?? '--'}',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: FontWeight.w500),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
                      const Expanded(child: SizedBox()),
                      if (_orderModel?.channelCode ==
                          MSXPayKrwRepository.CHANNEL_CODE_CV &&
                          _orderModel?.status?.toUpperCase() == "COMPLETED")
                        _buildBottomButton(),
                      if (_orderModel?.channelCode ==
                          MSXPayKrwRepository.CHANNEL_CODE_ALCHEMY_INDIA &&
                          _orderModel?.status?.toUpperCase() == "PENDING")
                        _buildGoPayButton(),
                      const SizedBox(
                        height: MSXUIConstants.px_12,
                      ),
                      SizedBox(
                        height: MediaQuery.of(context).padding.bottom,
                      )
                    ],
                  ),
                ))
              ],
            ),
    );
  }

  Widget _buildGoPayButton() {
    return InkWell(
      onTap: () {
        pushToWebView(url: _orderModel?.paymentUrl);
      },
      child: Container(
        height: MSXUIConstants.px_48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: context.cvColors().textFirst,
            borderRadius: BorderRadius.circular(999)),
        child: Text(
          context.l10n().msx_pay_go_pay,
          style: context.cvColors().textInverseMain.s16W500,
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return InkWell(
      onTap: () {
        if (widget.args?.transactionModel != null) {
          ///从资金记录进来的
          context.push(
              '${MSXPayRouterManifest.MSXPaySavoBuy}?cryptoCurrency=${_orderModel?.crypto ?? 'USDT'}&fiatAmount=${_orderModel?.fiatAmount ?? '0'}&fiatCurrency=${_orderModel?.fiat ?? ''}&channel=${_orderModel?.channel??''}');
        } else {
          context.popHybrid(true);
        }
      },
      child: Container(
        height: MSXUIConstants.px_48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: context.cvColors().textFirst,
            borderRadius: BorderRadius.circular(999)),
        child: Text(
          context.l10n().msx_pay_buy_again,
          style: context.cvColors().textInverseMain.s16W500,
        ),
      ),
    );
  }
  String _getOrderPayMethod(BuildContext context, MSXPayOrderModel? orderModel) {
    if (orderModel == null) return '--';
    return '${orderModel.payMethod?.typeName ?? ''} ${orderModel.payMethod?.account ?? ''}';
  }

  String _last4(String? value) {
    if (value == null) return '';
    if (value.length <= 4) {
      return value;
    }
    return value.substring(value.length - 4);
  }

  Widget _getOrderStatu(BuildContext context, MSXPayOrderModel? orderModel) {
    // "status": 2,// 状态：1-处理中 2-成功 3-失败 4-已撤销
    if (orderModel == null) return Container();

    switch (orderModel.status?.toUpperCase()) {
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
              '${context.l10n().msx_pay_order_status_pending}...${_expireTimeStr.isNotEmpty ? ' $_expireTimeStr' : ''}',
              style: context.cvColors().textSecond.s14W500,
            )
          ],
        );
        ;
      case "TRANSFER": //处理中
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayProcesss),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().msx_pay_order_status_transfer,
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
            Text(context.l10n().msx_pay_order_status_expire,
                style: context.cvColors().textError.s14W500)
          ],
        );
      case "COMPLETED":
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupaySuccess, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().msx_pay_order_status_completed,
                style: context.cvColors().textSuccess.s14W500)
          ],
        );
      case "FAILED":
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayFail, noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(height: 8),
            Text(context.l10n().msx_pay_order_status_failed,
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

String _getCryptoFiatRateText(MSXPayOrderModel? orderModel) {
  if (orderModel == null) return '';
  if (orderModel.crypto != null && orderModel.fiat != null && orderModel.cryptoFiatRate != null) {
    return '1 ${orderModel.crypto?.toUpperCase() ?? ''} ≈ ${orderModel.cryptoFiatRate} ${orderModel.fiat?.toUpperCase()}';
  }
  return '';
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

String _getFormattedAmount(MSXPayOrderModel? orderModel, int currentUserId) {
  if (orderModel == null) return '--';
  if (orderModel.tradeType.equalsIgnoreCase('buy')) {
    return '${orderModel.cryptoAmount == null ? '' : '+'}${orderModel.cryptoAmount ?? '--'} ${orderModel.crypto ?? ''}';
  } else {
    return '${orderModel.cryptoAmount == null ? '' : '-'}${orderModel.cryptoAmount ?? '--'} ${orderModel.crypto ?? ''}';
  }
}
