import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:msx/msx_pay/msx_krw/msx_controller/msx_pay_krw_controller.dart';
import 'package:msx/msx_pay/msx_krw/msx_dialog/msx_pay_krw_selected_bank_card_dialog.dart';
import 'package:msx/msx_pay/msx_krw/msx_model/msx_pay_krw_model.dart';

class MSXPayKrwConfirmOrderPage extends StatefulWidget {
  final MSXKrwPaymentModel krwPaymentModel;

  const MSXPayKrwConfirmOrderPage(this.krwPaymentModel, {super.key});

  @override
  State<MSXPayKrwConfirmOrderPage> createState() =>
      MSXJuPayKrwConfirmOrderPageState();
}

class MSXJuPayKrwConfirmOrderPageState extends State<MSXPayKrwConfirmOrderPage> {
  final MSXPayKrwController _msxPayKrwController = Get.put(MSXPayKrwController());

  @override
  void initState() {
    super.initState();
    _msxPayKrwController.defaultBankCardForPay.value =
        MSXPayService.krwController?.defaultBankCardForPay;
    _msxPayKrwController.queto(
        widget.krwPaymentModel.channel,
        widget.krwPaymentModel.fiat,
        widget.krwPaymentModel.fiatAmount,
        widget.krwPaymentModel.crypto);
  }

  @override
  void dispose() {
    super.dispose();
    if (mounted) {
      _msxPayKrwController.isLoadConfirmOrder.value = true;
    }
    Get.delete<MSXPayKrwController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_confirm_pay,
      ),
      body: LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent, child: _buildConfirmOrder()),
    );
  }

  /**
   * 构建订单信息
   */
  Widget _buildConfirmOrder() {
    return Obx(() => SafeArea(
          child: Column(
            children: [
              Text(context.l10n().msx_pay_form_payment_amount),
              const SizedBox(
                height: MSXUIConstants.px_8,
              ),
              Skeletonizer(
                enabled: _msxPayKrwController.isLoadConfirmOrder.value,
                child: AutoSizeText(
                  '${_msxPayKrwController.msxPayKrwModel.value?.paymentAmount ?? ''} ${_msxPayKrwController.msxPayKrwModel.value?.paymentCurrency}',
                  style: context
                      .cvColors()
                      .textFirst
                      .s28W600
                      .copyWith(fontSize: 64, fontWeight: FontWeight.w500),
                  maxFontSize: 64,
                  maxLines: 1,
                ),
              ),
              const SizedBox(
                height: MSXUIConstants.px_32,
              ),
              _buildBankCard(),
              const SizedBox(
                height: MSXUIConstants.px_16,
              ),
              _builbOrderInfo(),
              Expanded(child: Container()),
              _buildBankDes(),
              const SizedBox(
                height: MSXUIConstants.px_16,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: MSXUIConstants.px_12),
                child: SliderButton(
                  enabled: _msxPayKrwController.defaultBankCardForPay.value != null,
                  text: context.l10n().msx_pay_form_slide_to_confirm_payment,
                  onSlideCompleteAdvanced: (controller) async {
                    controller.success(expanded: true, highlighted: false);
                    await _msxPayKrwController.createOrder(
                        context,
                        widget.krwPaymentModel.channel,
                        _msxPayKrwController
                            .msxPayKrwModel.value?.paymentCurrency,
                        _msxPayKrwController.msxPayKrwModel.value?.paymentAmount,
                        widget.krwPaymentModel.crypto,
                        _msxPayKrwController.defaultBankCardForPay.value?.id);
                    controller.reset();
                  },
                ),
              )
            ],
          ).intoPadding(
            padding: EdgeInsets.only(
                top: MSXUIConstants.px_40,
                left: MSXUIConstants.commonPageMarginPro,
                right: MSXUIConstants.commonPageMarginPro,
                bottom: kJCScreenUtil.sheetBottomPadding),
          ),
        ));
  }

  /**
   * 构建银行卡
   */
  Widget _buildBankCard() {
    return InkWell(
      onTap: () {
        showKrwSelectedBankCardDialog(context, (card) {
          context.popHybrid();
          _msxPayKrwController.defaultBankCardForPay.value = card;
          _msxPayKrwController.defaultBankCardForPay.refresh();
          _msxPayKrwController.canNextByConfirmOrder();
        });
      },
      child: Skeletonizer(
        enabled: _msxPayKrwController.isLoadConfirmOrder.value,
        child: Container(
          height: MSXUIConstants.px_62,
          padding:
              const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
            border:
                BoxBorder.all(width: 1, color: context.cvColors().borderSubtle),
          ),
          child: _msxPayKrwController.defaultBankCardForPay.value == null
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      context.l10n().msx_pay_krw_select_payment_bank,
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    SvgPicture.asset(
                      context.assetNoDark(
                          MsximageAsset.assetSvgMsxJupayCategoryDropdown),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _msxPayKrwController
                                    .defaultBankCardForPay.value?.bankName ??
                                '',
                            style: context.cvColors().textFirst.s14W500,
                          ),
                          const SizedBox(
                            height: MSXUIConstants.px_2,
                          ),
                          AutoSizeText(
                              minFontSize: 8,
                              maxLines: 1,
                              '${_msxPayKrwController.defaultBankCardForPay.value?.cardNumber}')
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          context.l10n().msx_pay_deposit_update,
                          style: context.cvColors().textSecond.s14W400,
                        ),
                        SvgPicture.asset(
                          context.asset(
                            MsximageAsset.assetSvgMsxJupayCategoryDropdown,
                          ),
                          width: 12,
                          height: 12,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst, BlendMode.srcIn),
                        )
                      ],
                    )
                  ],
                ),
        ),
      ),
    );
  }

  /**
   * 构建订单信息
   */
  Widget _builbOrderInfo() {
    return Skeletonizer(
      enabled: _msxPayKrwController.isLoadConfirmOrder.value,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                context.l10n().msx_pay_savo_exchange_rate,
                style: context.cvColors().textThird.s14W400,
              ),
              const SizedBox(
                height: MSXUIConstants.px_12,
              ),
              Text(
                context.l10n().msx_pay_savo_expected_gain,
                style: context.cvColors().textThird.s14W400,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Text(
                    '1 ${widget.krwPaymentModel.crypto} ≈ ${_msxPayKrwController.msxPayKrwModel.value?.exchangeRate} ${_msxPayKrwController.msxPayKrwModel.value?.paymentCurrency}',
                    style: context.cvColors().textFirst.s14W500,
                  ),
                ],
              ),
              const SizedBox(
                height: MSXUIConstants.px_12,
              ),
              Text(
                '${_msxPayKrwController.msxPayKrwModel.value?.cryptoAmount} ${widget.krwPaymentModel.crypto}',
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          )
        ],
      ),
    );
  }

  /**
   * 构建银行卡描述
   */
  Widget _buildBankDes() {
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.px_12),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().msx_pay_deposit_kind_reminde,
            style: context.cvColors().textFirst.s12W500,
          ),
          const SizedBox(
            height: MSXUIConstants.px_12,
          ),
          Text(
            context.l10n().msx_pay_deposit_kint_reminde_value_one,
            style: context.cvColors().textSecond.s12W400,
          ),
          Text(
            context
                .l10n()
                .msx_pay_deposit_kint_reminde_value_two
                .format([_msxPayKrwController.userAuth.value?.realName ?? '--']),
            style: context.cvColors().textSecond.s12W400,
          ),
        ],
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        // _juPayKrwController.startTimer(() {
        //   _juPayKrwController.queto(
        //       widget.krwPaymentModel.channel,
        //       widget.krwPaymentModel.fiat,
        //       widget.krwPaymentModel.fiatAmount,
        //       widget.krwPaymentModel.crypto);
        // });
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        // _juPayKrwController.canceTimer();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
