import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_band_manager_page.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_savo/msx_controller/msx_cexpay_savo_deposit_controller.dart';

class MSXPaySavoOrder extends StatefulWidget {
  const MSXPaySavoOrder({super.key});

  @override
  State<MSXPaySavoOrder> createState() => MSXJuPaySavoOrderState();
}

class MSXJuPaySavoOrderState extends State<MSXPaySavoOrder> {
  final MSXPaySavoDepositController _mController =
      Get.find<MSXPaySavoDepositController>();

  @override
  void initState() {
    _mController.loading.value = true;
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
    _mController.clearOrderDetails();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().msx_pay_confirm_pay,
        ),
        body: LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent,
          child: Obx(
            () => MSXPayCommonSafeAreaPadding(
              top: MSXUIConstants.px_40,
              child: Column(
                children: [
                  Text(
                    context.l10n().msx_pay_form_payment_amount,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_8,
                  ),
                  _buildOrderAmount(),
                  const SizedBox(
                    height: MSXUIConstants.px_32,
                  ),
                  _buildDebitCard(),
                  if (_mController.loading.value == true ||
                      _mController.savoBankCard.value != null)
                    const SizedBox(
                      height: MSXUIConstants.px_16,
                    ),
                  if (_mController.loading.value == true ||
                      _mController.savoBankCard.value != null)
                    _buildPaymentDes(),
                  Expanded(child: Container()),
                  Padding(
                    padding: const EdgeInsets.only(bottom: MSXUIConstants.px_12),
                    child: SliderButton(
                      enabled: _mController.canConfrimOrder(),
                      text: context.l10n().msx_pay_form_slide_to_confirm_payment,
                      onSlideCompleteAdvanced: (controller) async {
                        controller.success(expanded: true, highlighted: false);
                        if (_mController.canConfrimOrder()) {
                          _mController.toSumsub(context,
                              onSuccess: (value) {
                                controller.reset();
                              });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
  }

  ///构建订单金额
  Widget _buildOrderAmount() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
            child: Center(child: AutoSizeText(
              '${_mController.fiatAmount} ${_mController.fiat.value.currency}',
              style: context
                  .cvColors()
                  .textFirst
                  .s28W600
                  .copyWith(fontSize: 64, fontWeight: FontWeight.w500),
              maxFontSize: 64,
              maxLines: 1,
            ),)),
      ],
    );
  }

  ///构建卡片信息
  Widget _buildDebitCard() {
    return Container(
        height: MSXUIConstants.px_60,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
            border: BoxBorder.all(
                width: 1, color: context.cvColors().borderSubtle)),
        child: _buildBandCard());
  }

  Widget _buildBandCard() {
    if (_mController.loading.value == false &&
        _mController.isBindCard.value != true) {
      return InkWell(
        onTap: () {
          // _mController.getBindCardUrl(context);
          showModalBottomSheet(
              isScrollControlled: true,
              isDismissible: true,
              context: context,
              enableDrag: true,
              barrierColor: context.cvColors().toastBackground,
              backgroundColor: context.cvColors().bgFirst,
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
              builder: (context) {
                return SafeArea(
                  child: MSXPaySavoBankManager(
                    channelId: _mController.channel.value.channelId,
                    currency: _mController.fiat.value.currency,
                    isSheet: true,
                  ),
                );
              });
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
                child: Text(
              context.l10n().msx_pay_select_bank_card_title,
              style: context.cvColors().textFirst.s14W500,
            )),
            SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxJupayCategoryDropdown),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            ),
          ],
        ).intoPadding(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.commonPageMarginPro)),
      );
    } else {
      return GestureDetector(
        child: Skeletonizer(
            enabled: _mController.loading.value,
            child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${context.l10n().msx_pay_savo_debit_card} ${_mController.savoBankCard.value?.cardNum}',
                    style: context.cvColors().textFirst.s16W500,
                  ),
                  Text(
                              _mController.savoBankCard.value?.currency ??
                                  (_mController.loading.value == true
                                      ? 'USD'
                                      : ""),
                              style: context.cvColors().textThird.s12W400),
                ],
              ),
            ),
            const Expanded(child: SizedBox()),
            Text(
              context.l10n().msx_pay_deposit_update,
              style: context.cvColors().textSecond.s14W400,
            ),
            const SizedBox(
              width: MSXUIConstants.px_6,
            ),
            if(_mController.loading.value != true)
              SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxJupayCategoryDropdown),
                colorFilter: ColorFilter.mode(
                    context
                        .cvColors()
                        .textFirst, BlendMode.srcIn),
              ),
          ],
        )).intoPadding(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.commonPageMarginPro)),
        onTap: () {
          if (_mController.loading.value != false) {
            return;
          }
          showModalBottomSheet(
              isScrollControlled: true,
              isDismissible: true,
              context: context,
              enableDrag: true,
              barrierColor: context.cvColors().toastBackground,
              backgroundColor: context.cvColors().bgFirst,
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
              builder: (context) {
                return SafeArea(
                  child: MSXPaySavoBankManager(
                    channelId: _mController.channel.value.channelId,
                    currency: _mController.fiat.value.currency,
                    isSheet: true,
                  ),
                );
              });
        },
      );
    }
  }

  ///订单详细
  Widget _buildPaymentDes() {
    return Column(
      children: [
        _buildPaymentDesItem(
            context.l10n().msx_pay_savo_exchange_rate,
            '1 ${_mController.crypto.value.currency} ≈ ${_mController.limit.value?.exchangeRate == null ? '--' : _mController.getFiatValueFromRate(_mController.limit.value?.exchangeRate ?? '1.0')} ${_mController.fiat.value.currency}',
            0),
        const SizedBox(
          height: MSXUIConstants.px_16,
        ),
        _buildPaymentDesItem(
            context.l10n().juapy_savo_exchange_rate,
            '${_mController.limit.value?.fee ?? '--'} ${_mController.crypto.value.currency}',
            1),
        const SizedBox(
          height: MSXUIConstants.px_16,
        ),
        _buildPaymentDesItem(
            context.l10n().msx_pay_savo_expected_gain,
            '${_mController.limit.value?.cryptoAmount ?? '--'} ${_mController.crypto.value.currency}',
            2),
      ],
    );
  }

  Widget _buildPaymentDesItem(String key, String value, int index) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Skeletonizer(
            enabled: _mController.loading.value,
            child: Text(
          key,
          style: context.cvColors().textThird.s14W400,
        )),
        Expanded(
            child: Align(
                alignment: Alignment.centerRight,
                child: Skeletonizer(
                    enabled: _mController.loading.value,
                    child: Text(
                  value,
                  style: context.cvColors().textFirst.s14W500,
                )))),
        Visibility(
            visible: _mController.loading.value == false && index == 0,
            child: Text(' (${_mController.countdownTime.value}s)',
                style: context.cvColors().textThird.s14W500))
      ],
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _mController.requestBankCardList(true);
        _mController.startTimer();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _mController.canceTimer();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
