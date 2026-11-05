import 'dart:convert';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';
import 'package:msx/msx_pay/msx_savo/msx_model/msx_cexpay_savo_model.dart';
import 'package:msx/msx_pay/msx_vnd/msx_controller/msx_pay_vnd_controller.dart';
import 'package:msx/msx_pay/msx_vnd/msx_widget/msx_cexpay_savo_crypto_list_dialog.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';

class MSXPayVndConfirmOrderPage extends StatefulWidget {
  final MSXKrwPaymentModel? krwPaymentModel;

  const MSXPayVndConfirmOrderPage(this.krwPaymentModel, {super.key});

  @override
  State<MSXPayVndConfirmOrderPage> createState() =>
      MSXJuPayVndConfirmOrderPageState();
}

class MSXJuPayVndConfirmOrderPageState extends State<MSXPayVndConfirmOrderPage> {
  final MSXPayVndController _msxPayVndController = Get.put(MSXPayVndController());

  MSXSavoChannels? get _channelInfo => widget
              .krwPaymentModel?.channelInfo?.isNotEmpty ==
          true
      ? MSXSavoChannels.fromJson(json.decode(widget.krwPaymentModel!.channelInfo!))
      : null;

  @override
  void initState() {
    super.initState();
    _msxPayVndController.defaultBankCardForPay.value =
        MSXPayService.krwController?.defaultBankCardForPay;
    _msxPayVndController.queto(
        widget.krwPaymentModel?.channel,
        widget.krwPaymentModel?.fiat,
        widget.krwPaymentModel?.fiatAmount,
        widget.krwPaymentModel?.crypto);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ever(_msxPayVndController.finishPage, (finishPage) {
        if (finishPage) {
          XCMToast.message(context.l10n().msx_pay_rate_changed);
          context.popHybrid();
        }
      });
    });
  }

  @override
  void dispose() {
    super.dispose();
    _msxPayVndController.isLoadConfirmOrder.value = true;
    Get.delete<MSXPayVndController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_remittance_confirm_order,
      ),
      body: LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent, child: _buildConfirmOrder()),
    );
  }

  /**
   * 构建订单信息
   */
  Widget _buildConfirmOrder() {
    return Obx(
      () => Column(
        children: [
          Text(
            context.l10n().msx_pay_form_payment_amount,
            style: context.cvColors().textThird.s14W400,
          ),
          const SizedBox(
            height: MSXUIConstants.px_8,
          ),
          Skeletonizer(
            enabled: _msxPayVndController.isLoadConfirmOrder.value,
            child: AutoSizeText(
              '${_msxPayVndController.msxPayKrwModel.value?.paymentAmount ?? ''} ${_msxPayVndController.msxPayKrwModel.value?.paymentCurrency}',
              style:
                  context.cvColors().textFirst.s28W600.copyWith(fontSize: 64),
              maxLines: 1,
              maxFontSize: 64,
            ),
          ),
          const SizedBox(
            height: MSXUIConstants.px_32,
          ),
          _buildOrderInfo(),
          Expanded(child: Container()),
          SliderButton(
            enabled: _msxPayVndController.isCanNextConirmOrder.value,
            text: context.l10n().msx_pay_form_slide_to_confirm_payment,
            onSlideCompleteAdvanced: (controller) async {
              controller.success(expanded: true, highlighted: false);
              await _msxPayVndController.createOrder(
                  context,
                  widget.krwPaymentModel?.channel,
                  _msxPayVndController.msxPayKrwModel.value?.paymentCurrency,
                  _msxPayVndController.msxPayKrwModel.value?.paymentAmount,
                  widget.krwPaymentModel?.crypto,
                  null);;
              controller.reset();
            },
          ),
          const SizedBox(height: MSXUIConstants.px_12,),
          // MSXCommonButton(
          //   context.l10n().continue_txt,
          //   enable: _juPayVndController.isCanNextConirmOrder.value,
          //   enableBackgroundColor: context.cvColors().main,
          //   onTap: () {
          //     _juPayVndController.createOrder(
          //         context,
          //         widget.krwPaymentModel?.channel,
          //         _juPayVndController.jupayKrwModel.value?.paymentCurrency,
          //         _juPayVndController.jupayKrwModel.value?.paymentAmount,
          //         widget.krwPaymentModel?.crypto,
          //         null);
          //   },
          // )
        ],
      ).intoPadding(
          padding: EdgeInsets.only(
              top: MSXUIConstants.px_40,
              left: MSXUIConstants.commonPageMarginPro,
              right: MSXUIConstants.commonPageMarginPro,
              bottom: Platform.isIOS
                  ? (kJCScreenUtil.sheetBottomPadding +
                      MediaQuery.of(context).padding.bottom)
                  : kJCScreenUtil.sheetBottomPadding)),
    );
  }

  /**
   * 构建订单信息
   */
  Widget _buildOrderInfo() {
    return Skeletonizer(
      enabled: _msxPayVndController.isLoadConfirmOrder.value,
      child: Container(
        width: double.infinity,
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  context.l10n().msx_pay_savo_expected_gain,
                  style: context.cvColors().textThird.s14W400.copyWith(height: 1),
                ),
                Expanded(
                    child: Text(
                  '${_msxPayVndController.msxPayKrwModel.value?.cryptoAmount} ${widget.krwPaymentModel?.crypto}',
                  style: context.cvColors().textFirst.s14W500.copyWith(height: 1),
                  textAlign: TextAlign.end,
                )),
              ],
            ),
            const SizedBox(
              height: MSXUIConstants.px_12,
            ),
            Row(
              children: [
                Obx(() => Text(
                  "${context.l10n().msx_pay_exchange_rate}(${_msxPayVndController.displayMinForExchangeRate.value}:${_msxPayVndController.displaySecForExchangeRate.value})",
                  style: context.cvColors().textThird.s14W400.copyWith(height: 1),
                )),
                Expanded(
                  child: AutoSizeText(
                    '1 ${widget.krwPaymentModel?.crypto} ≈ ${_msxPayVndController.msxPayKrwModel.value?.exchangeRate} ${_msxPayVndController.msxPayKrwModel.value?.paymentCurrency}',
                    style: context.cvColors().textFirst.s14W500.copyWith(height: 1),
                    maxLines: 1,
                    textAlign: TextAlign.end,
                    minFontSize: 8,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: MSXUIConstants.px_12,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  context.l10n().msx_pay_remittance_payment_channel,
                  style: context.cvColors().textThird.s14W400.copyWith(height: 1),
                ),
                const Expanded(
                  child: SizedBox(),
                ),
                Row(
                  children: [
                    SizedBox(
                      width: MSXUIConstants.px_16,
                      height: MSXUIConstants.px_16,
                      child: MSXJCNetWorkImage(
                        _channelInfo?.icon ?? "",
                        fit: BoxFit.contain,
                        placeholderWidget: Container(
                          color: context.cvColors().inputBackground,
                        ),
                        borderRadius: MSXUIConstants.px_4,
                      ),
                    ),
                    const SizedBox(
                      width: MSXUIConstants.px_8,
                    ),
                    Text(
                      _channelInfo?.channel ?? "",
                      style: context.cvColors().textFirst.s14W500.copyWith(height: 1),
                    ),
                    GestureDetector(
                      child: Container(
                        color: Colors.transparent,
                        padding: const EdgeInsetsDirectional.only(
                            start: MSXUIConstants.px_8),
                        child: SvgPicture.asset(
                          context
                              .assetNoDark(MsximageAsset.assetSvgMsxJupayMoreInfo),
                          width: MSXUIConstants.px_16,
                          height: MSXUIConstants.px_16,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcIn),
                        ),
                      ),
                      onTap: () {
                        showMorePayInfo(context);
                      },
                    )
                  ],
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
