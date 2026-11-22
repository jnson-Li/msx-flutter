import 'dart:convert';
import 'dart:io';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_deposit/msx_inr/msx_controller/msx_pay_inr_controller.dart';
import 'package:msx/msx_pay/msx_deposit/msx_inr/msx_model/msx_pay_inr_order_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_fiat_payment_config.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:skeletonizer/skeletonizer.dart';

class MSXPayInrConfirmOrderPage extends StatefulWidget {
  final MSXInrPaymentArgs? paymentArgs;

  const MSXPayInrConfirmOrderPage(this.paymentArgs, {super.key});

  @override
  State<MSXPayInrConfirmOrderPage> createState() =>
      _MSXPayInrConfirmOrderPageState();
}

class _MSXPayInrConfirmOrderPageState extends State<MSXPayInrConfirmOrderPage> {
  final MSXPayInrController _msxPayInrController = Get.put(MSXPayInrController());

  MSXFiatPaymentChannel? get _channelInfo => widget
              .paymentArgs?.channelInfo?.isNotEmpty ==
          true
      ? MSXFiatPaymentChannel.fromJson(json.decode(widget.paymentArgs!.channelInfo!))
      : null;

  @override
  void initState() {
    super.initState();
    _msxPayInrController.loadQuote(
        widget.paymentArgs?.channel,
        widget.paymentArgs?.fiat,
        widget.paymentArgs?.fiatAmount,
        widget.paymentArgs?.crypto);
  }

  @override
  void dispose() {
    super.dispose();
    _msxPayInrController.isLoadConfirmOrder.value = true;
    Get.delete<MSXPayInrController>();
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
            enabled: _msxPayInrController.isLoadConfirmOrder.value,
            child: AutoSizeText(
              '${_msxPayInrController.quote.value?.paymentAmount ?? ''} ${_msxPayInrController.quote.value?.paymentCurrency}',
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
          MSXCommonButton(
            context.l10n().continue_txt,
            enable: _msxPayInrController.canConfirmOrder.value,
            enableBackgroundColor: context.cvColors().main,
            onTap: () {
              _msxPayInrController.createOrder(
                  context,
                  widget.paymentArgs?.channel,
                  _msxPayInrController.quote.value?.paymentCurrency,
                  _msxPayInrController.quote.value?.paymentAmount,
                  widget.paymentArgs?.crypto);
            },
          )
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
      enabled: _msxPayInrController.isLoadConfirmOrder.value,
      child: Container(
        width: double.infinity,
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  context.l10n().msx_pay_savo_expected_gain,
                  style: context
                      .cvColors()
                      .textThird
                      .s14W400
                      .copyWith(height: 1),
                ),
                Expanded(
                    child: Text(
                  '${_msxPayInrController.quote.value?.cryptoAmount} ${widget.paymentArgs?.crypto}',
                  style: context
                      .cvColors()
                      .textFirst
                      .s14W500
                      .copyWith(height: 1),
                  textAlign: TextAlign.end,
                )),
              ],
            ),
            const SizedBox(
              height: MSXUIConstants.px_12,
            ),
            Row(
              children: [
                Text(
                  "${context.l10n().msx_pay_exchange_rate}",
                  style: context
                      .cvColors()
                      .textThird
                      .s14W400
                      .copyWith(height: 1),
                ),
                Expanded(
                  child: AutoSizeText(
                    '1 ${widget.paymentArgs?.crypto} ≈ ${_msxPayInrController.quote.value?.exchangeRate} ${_msxPayInrController.quote.value?.paymentCurrency}',
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W500
                        .copyWith(height: 1),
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
                  style: context
                      .cvColors()
                      .textThird
                      .s14W400
                      .copyWith(height: 1),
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
                      style: context
                          .cvColors()
                          .textFirst
                          .s14W500
                          .copyWith(height: 1),
                    ),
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
