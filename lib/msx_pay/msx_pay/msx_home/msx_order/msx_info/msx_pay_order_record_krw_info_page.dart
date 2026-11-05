
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_constant/msx_pay_order_record_status.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_info/msx_widget/msx_pay_order_record_info_row.dart';

class MSXPayOrderRecordKrwInfoPage extends StatefulWidget {
  final MSXPayOrderRecordInfoArgs? args;

  const MSXPayOrderRecordKrwInfoPage({Key? key, this.args}) : super(key: key);

  @override
  State<MSXPayOrderRecordKrwInfoPage> createState() => MSX_JuPayOrderRecordInfoPage();
}

class MSX_JuPayOrderRecordInfoPage extends State<MSXPayOrderRecordKrwInfoPage> {
  late MSXPayHomeController payHomeController;
  final networkRepository = MSXPayKrwRepository();
  late MSXPayOrderModel? _orderModel;
  bool _isLoading = true;
  bool _isEnableAppeal = false;
  bool _isEnableAgainBuy = false;
  bool _isEnableBottomTap = false;
  String _BottomButtonTitle = '';
  bool _isDisplayBottomButton = true;

  @override
  void initState() {
    _initialize();
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _initialize() {
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController = Get.find<MSXPayHomeController>();
    } else {
      payHomeController = Get.put<MSXPayHomeController>(MSXPayHomeController());
    }
    _orderModel = widget.args?.orderModel;
    if (_orderModel == null) {
      final tx = widget.args?.transactionModel;
      //network request
      if (tx != null && tx.txId != null) {
        fetchOrderDetail(tx.txId ?? '');
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } else if (_orderModel?.status?.toUpperCase() != MSXPayOrderRecordStatus.completed) {
      fetchOrderDetail(_orderModel?.txId ?? '');
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void fetchOrderDetail(String txId) async {
    final result = await networkRepository.fetchKrwOrderInfo(txId);
    if (result != null) {
      if (widget.args?.orderModel != null) {}
      widget.args?.orderModel?.status = result.status;
      if(_orderModel==null){
        _orderModel=result;
      }else {
        _orderModel?.updateFrom(result);
      }
    }
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    _setupBottomButtonNeedParam(context, _orderModel);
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
          : SafeArea(child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 40,
          ),
          SizedBox(
            height: 31,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                  _getFormattedAmount(
                      _orderModel, payHomeController.userInfoModel?.userId ?? -1),
                  style: context.cvColors().textFirst.s30W700),
            ]),
          ),
          const SizedBox(height: 14),
          _getOrderStatue(context, _orderModel),
          const SizedBox(height: 32),
          const MSXCommonDividerLine(),
          const SizedBox(height: 20),
          Padding(
              padding: const EdgeInsets.only(left: 16, right: 16),
              child:
              _buildOrderInfoList(context, _orderModel, leftItemWidth, rightItemWidth)),
          const Spacer(),
          Visibility(
              visible: _isDisplayBottomButton,
              child: InkWell(
                  onTap: () async {
                    if (_isEnableAppeal) {
                      context.push(MSXPayRouterManifest.MSXPayKrwAppealPage,
                          extra: MSXPayOrderRecordInfoArgs(orderModel: _orderModel));
                    } else if (_isEnableAgainBuy) {
                      context.replace(
                          '${MSXPayRouterManifest.MSXPaySavoBuy}?cryptoCurrency=${_orderModel?.crypto ?? 'USDT'}&fiatAmount=${_orderModel?.fiatAmount ?? '0'}&fiatCurrency=${_orderModel?.fiat ?? ''}&channel=${_orderModel?.channel??''}');
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _isEnableBottomTap
                          ? context.cvColors().bgInversePrimary
                          : context.cvColors().bgDisable,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    width: double.infinity,
                    height: 48,
                    alignment: Alignment.center,
                    child: Text(
                      _BottomButtonTitle,
                      style: _isEnableBottomTap
                          ? context.cvColors().textInverseMain.s16W500
                          : context.cvColors().textDisable.s16W500,
                    ),
                  ))),
          SizedBox(height: kJCScreenUtil.bottomBarHeight,),
        ],
      ),)
    );
  }

  Column _buildOrderInfoList(
    BuildContext context,
    MSXPayOrderModel? orderModel,
    double leftItemWidth,
    double rightItemWidth,
  ) {
    return Column(
      children: [
        // 订单ID（带复制按钮）
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_order_id,
          value: orderModel?.orderId ?? '',
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
          trailing: InkWell(
            onTap: () {
              Clipboard.setData(
                ClipboardData(text: orderModel?.orderId.toString() ?? ''),
              );
              XCMToast.success(context.l10n().copy_success);
            },
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxUserCopyIcon, noDark: true),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textSecond,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 支付金额
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_krw_order_amount,
          value: '${orderModel?.fiatAmount ?? '--'} ${orderModel?.fiat ?? '--'}',
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
        ),
        const SizedBox(height: 16),
        Visibility(
            visible: orderModel?.realFiatAmount!=null,
            child: Padding(padding: const EdgeInsets.only(bottom: 16),child:
            MSXPayOrderRecordInfoRow(
              label: context.l10n().msx_pay_krw_real_order_amount,
              value: '${orderModel?.realFiatAmount ?? '--'} ${orderModel?.fiat ?? '--'}',
              leftWidth: leftItemWidth,
              rightWidth: rightItemWidth,
            )
              ,)),
        // 支付方式
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_payment_method,
          value: _getOrderPayMethod(context, orderModel),
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
        ),
        const SizedBox(height: 16),

        // 汇率
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_exchange_rate,
          value: _getCryptoFiatRateText(orderModel),
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
        ),
        const SizedBox(height: 16),

        // 渠道
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_channel,
          value: orderModel?.channel ?? '--',
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
        ),
        const SizedBox(height: 16),

        // 创建时间
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_create_time,
          value: orderModel?.createTime?.formatAsDateTime() ?? '--',
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
        ),
        const SizedBox(height: 16),

        // 完成时间
        MSXPayOrderRecordInfoRow(
          label: context.l10n().msx_pay_complete_time,
          value: orderModel?.completeTime?.formatAsDateTime() ?? '--',
          leftWidth: leftItemWidth,
          rightWidth: rightItemWidth,
        ),
      ],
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

  Widget _getOrderStatue(BuildContext context, MSXPayOrderModel? orderModel) {
    // "status": 2,// 状态：1-处理中 2-成功 3-失败 4-已撤销
    if (orderModel == null) return Container();

    switch (orderModel.status?.toUpperCase()) {
      case MSXPayOrderRecordStatus.pending: // 无超时机制 显示处理中
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayProcesss,noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(
              '${context.l10n().msx_pay_order_status_pending}',
              style: context.cvColors().textSecond.s14W500,
            )
          ],
        );
      case MSXPayOrderRecordStatus.transfer: //处理中
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxJupayProcesss,noDark: true),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(context.l10n().msx_pay_order_status_transfer,
                style: context.cvColors().textSecond.s14W500)
          ],
        );
      case MSXPayOrderRecordStatus.expire:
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
      case MSXPayOrderRecordStatus.canceled:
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
      case MSXPayOrderRecordStatus.completed:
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
      case MSXPayOrderRecordStatus.failed:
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

  _setupBottomButtonNeedParam(BuildContext context, MSXPayOrderModel? orderModel) {
    // "status": 2,// 状态：1-处理中 2-成功 3-失败 4-已撤销
    _BottomButtonTitle = context.l10n().msx_pay_krw_uploadVoucher;
    _isEnableBottomTap = false;
    _isEnableAppeal = false;
    _isEnableAgainBuy = false;

    if (orderModel?.receiptStatus == 1) {
      _BottomButtonTitle = context.l10n().msx_pay_krw_has_voucher;
      _isEnableBottomTap = false;
      return;
    }

    if (orderModel == null) return;

    switch (orderModel.status?.toUpperCase()) {
      case MSXPayOrderRecordStatus.pending:
        _isDisplayBottomButton = false;
        _isEnableBottomTap = false;
        _isEnableAgainBuy = false;
        return;
      case MSXPayOrderRecordStatus.transfer:
      case MSXPayOrderRecordStatus.expire:
      case MSXPayOrderRecordStatus.canceled:
      case MSXPayOrderRecordStatus.failed:
        _isDisplayBottomButton = true;
        _BottomButtonTitle = context.l10n().msx_pay_krw_uploadVoucher;
        _isEnableBottomTap = true;
        _isEnableAppeal = true;
        return;
      case MSXPayOrderRecordStatus.completed:
        _isDisplayBottomButton = true;
        _BottomButtonTitle = context.l10n().msx_pay_krw_buy_again;
        _isEnableBottomTap = true;
        _isEnableAgainBuy = true;
        return;
      default:
        _isEnableBottomTap = false;
        _isEnableAgainBuy = false;
        return;
    }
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

String _getFormattedAmount(MSXPayOrderModel? orderModel, int currentUserId) {
  if (orderModel == null) return '--';
  if (orderModel.tradeType.equalsIgnoreCase('buy')) {
    return '${orderModel.cryptoAmount == null ? '' : '+'}${orderModel.cryptoAmount ?? '--'} ${orderModel.crypto ?? ''}';
  } else {
    return '${orderModel.cryptoAmount == null ? '' : '-'}${orderModel.cryptoAmount ?? '--'} ${orderModel.crypto ?? ''}';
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
