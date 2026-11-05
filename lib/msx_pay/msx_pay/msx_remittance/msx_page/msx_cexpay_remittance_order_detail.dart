import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_int_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';

class MSXJpRemittanceOrderDettail extends StatefulWidget {
  const MSXJpRemittanceOrderDettail(this.orderId,this.txId, {super.key});

  final String? orderId;
  final String? txId;

  @override
  State<MSXJpRemittanceOrderDettail> createState() =>
      MSX_JpRemittanceOrderDettailState();
}

class MSX_JpRemittanceOrderDettailState extends State<MSXJpRemittanceOrderDettail> {
  late MSXJpRemittanceController _mController;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXJpRemittanceController>()) {
      _mController = Get.find<MSXJpRemittanceController>(); // 若未懒加载
    } else {
      _mController = Get.put(MSXJpRemittanceController());
    }
    if(widget.orderId.isNotNullOrEmpty) {
      _mController.getOrderDetailById(widget.orderId);
    }else{
      _mController.getOrderDetailByTxId(widget.txId);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<MSXJpRemittanceController>()) {
        Get.find<MSXJpRemittanceController>().cryptoController.text = "";
      }
    });
  }
  @override
  void dispose() {
    super.dispose();
    _mController.isLoadOrderDetail.value=true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_savo_order_details,
      ),
      body: Obx(
        () => Skeletonizer(
          enabled: _mController.isLoadOrderDetail.value,
          child: Column(
            children: [
              const SizedBox(
                height: MSXUIConstants.px_40,
              ),
              // Text(
              //   '-${_mController.remittanceOrderDetail.value?.cryptoAmount} ${_mController.remittanceOrderDetail.value?.crypto}',
              //   style: context.cvColors().textFirst.s28W600,
              // ),
              Container(
                child: AutoSizeText(
                  '-${_mController.remittanceOrderDetail.value?.cryptoAmount} ${_mController.remittanceOrderDetail.value?.crypto}',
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
              const SizedBox(
                height: MSXUIConstants.px_8,
              ),
              _buildState(),
              const SizedBox(
                height: MSXUIConstants.px_52,
              ),
              _buildOrderItem(context.l10n().msx_pay_remittance_order_id,
                  '${_mController.remittanceOrderDetail.value?.orderId}',
                  icon: MsximageAsset.assetSvgMsxJupayCopy),
              _buildOrderItem(_mController.remittanceOrderDetail.value?.status==REVIEW?context.l10n().msx_pay_remittance_estimated_price:context.l10n().msx_pay_remittance_price,
                  '1 ${_mController.remittanceOrderDetail.value?.crypto} ≈ ${_mController.remittanceOrderDetail.value?.cryptoFiatRate} ${_mController.remittanceOrderDetail.value?.fiat}'),
              _buildOrderItem(context.l10n().msx_pay_remittance_amount,
                  '${_mController.remittanceOrderDetail.value?.cryptoAmount} ${_mController.remittanceOrderDetail.value?.crypto}'),
              _buildOrderItem(context.l10n().msx_pay_remittance_fee,
                  '${_mController.remittanceOrderDetail.value?.fee ?? '--'} ${_mController.remittanceOrderDetail.value?.crypto}'),
              _buildOrderItem(context.l10n().msx_pay_remittance_amount_received,
                  '${_mController.remittanceOrderDetail.value?.fiatAmount} ${_mController.remittanceOrderDetail.value?.fiat}'),
              _buildOrderItem(context.l10n().msx_pay_remittance_payment_method,
                  '${_mController.remittanceOrderDetail.value?.payMethod?.typeName} ${_mController.remittanceOrderDetail.value?.payMethod?.account}'),
              _buildOrderItem(
                  context.l10n().msx_pay_remittance_channel, '${_mController.remittanceOrderDetail.value?.channel?? '--'}'),
              _buildOrderItem(context.l10n().msx_pay_remittance_create_time,
                  '${_mController.remittanceOrderDetail.value?.createTime?.formatAsDateTime() ?? '--'}'),
              _buildOrderItem(context.l10n().msx_pay_remittance_complete_time,
                  '${_mController.remittanceOrderDetail.value?.completeTime?.formatAsDateTime() ?? '--'}'),
            ],
          ).intoPadding(
              padding: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.commonPageMargin)),
        ),
      ),
    );
  }

  String getPaymentCollection(String? type) {
    if (type == ALIPAYBRANK) {
      return context.l10n().msx_pay_remittance_alipay;
    } else {
      return context.l10n().msx_pay_remittance_bank;
    }
  }

  Widget _buildState() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
          context.asset(getStateIcon(_mController.remittanceOrderDetail.value?.status ?? ''), noDark: true),
          width: 16,
          height: 16,
        ),
        const SizedBox(
          width: MSXUIConstants.px_8,
        ),
        Text(
          getState(_mController.remittanceOrderDetail.value?.status ?? ''),
          style: getStateColor(_mController.remittanceOrderDetail.value?.status ?? ''),
        ),
      ],
    );
  }
  TextStyle getStateColor(String state){
    switch (state.toUpperCase()) {
      case REVIEW:
        return context.cvColors().textSecond.s14W500;
      case PROCESSING:
        return context.cvColors().textSecond.s14W500;
      case TRANSFER:
        return context.cvColors().textSecond.s14W500;
      case FAILED:
        return context.cvColors().textError.s14W500;
      case CANCELED:
        return  context.cvColors().textError.s14W500;
      case COMPLETED:
        return context.cvColors().textSuccess.s14W500;
      default:
        return context.cvColors().textSecond.s14W500;
    }
  }


  String getStateIcon(String state) {
    switch (state.toUpperCase()) {
      case REVIEW:
        return MsximageAsset.assetSvgMsxJupayProcesss;
      case PROCESSING:
        return MsximageAsset.assetSvgMsxJupayProcesss;
      case TRANSFER:
        return MsximageAsset.assetSvgMsxJupayProcesss;
      case FAILED:
        return MsximageAsset.assetSvgMsxJupayFail;
      case CANCELED:
        return MsximageAsset.assetSvgMsxJupayFail;
      case COMPLETED:
        return MsximageAsset.assetSvgMsxJupaySuccess;
      default:
        return '';
    }
  }

  String getState(String state) {
    switch (state.toUpperCase()) {
      case REVIEW:
        return context.l10n().msx_pay_remittance_review;
      case PROCESSING:
        return context.l10n().msx_pay_order_status_pending;
      case TRANSFER:
        return context.l10n().msx_pay_order_status_pending;
      case FAILED:
        return context.l10n().msx_pay_order_status_failed;
      case CANCELED:
        return  context.l10n().msx_pay_order_status_expire;
      case COMPLETED:
        return context.l10n().msx_pay_savo_complete;
      default:
        return '';
    }
  }

  Widget _buildOrderItem(String key, String value, {String? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            key,
            style: context.cvColors().textSecond.s14W400,
          ),
          Row(
            children: [
              AutoSizeText(
                minFontSize: 8,
                maxLines: 1,
                value,
                style: context.cvColors().textFirst.s14W500,
              ),
              Visibility(
                  visible: icon.isNotNullOrEmpty,
                  child: InkWell(
                    onTap: (){
                      Clipboard.setData(ClipboardData(text: value));
                      XCMToast.success(context.l10n().copy_success);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: MSXUIConstants.px_8,
                      ),
                      child: SvgPicture.asset(
                        MsximageAsset.assetSvgMsxJupayCopy,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn),
                      ),
                    ),
                  ))
            ],
          )
        ],
      ),
    );
  }
}
