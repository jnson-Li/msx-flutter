import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_model/msx_cexpay_remittance_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_payment_type.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:msx/msx_widgets/slider_button/src/action_slider_widget.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';

class MSXJpRemittanceConfirmOrder extends StatefulWidget {
  const MSXJpRemittanceConfirmOrder({super.key});

  @override
  State<MSXJpRemittanceConfirmOrder> createState() =>
      MSXJpRemittanceConfirmOrderState();
}

class MSXJpRemittanceConfirmOrderState extends State<MSXJpRemittanceConfirmOrder> {
  late MSXJpRemittanceController _mController;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXJpRemittanceController>()) {
      _mController = Get.find<MSXJpRemittanceController>(); // 若未懒加载
    } else {
      _mController = Get.put(MSXJpRemittanceController());
    }
    _actionSliderController = ActionSliderController();
    WidgetsBinding.instance.addPostFrameCallback((_){
      ever(_mController.bankCard, (_) {
        if (_mController.bankCard.value != null) {
          _mController.getQuoteSell();
        }
      });
      if (_mController.bankCard.value != null) {
        _mController.getQuoteSell();
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    _mController.isLoadConfirmOrder.value = true;
  }

  ActionSliderController? _actionSliderController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_confirm_pay,
      ),
      body: SafeArea(
        child: Obx(
              () => Column(
            children: [
              const SizedBox(
                height: MSXUIConstants.px_40,
              ),
              Text(
                context.l10n().msx_pay_form_payment_amount,
                style: context.cvColors().textFirst.s14W400,
              ),
              const SizedBox(
                height: MSXUIConstants.px_8,
              ),
              AutoSizeText(
                '${_mController.cryptoAmount} ${_mController.crypto.value.currency}',
                maxLines: 1,
                maxFontSize: 64,
                style: context
                    .cvColors()
                    .textFirst
                    .s28W600
                    .copyWith(fontSize: 64, fontWeight: FontWeight.w500),
              ),
              const SizedBox(
                height: MSXUIConstants.px_32,
              ),
              GestureDetector(
                child: Container(
                  width: double.infinity,
                  height: MSXUIConstants.px_66,
                  padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: MSXUIConstants.px_16),
                  decoration: BoxDecoration(
                      border: Border.all(
                          width: MSXUIConstants.px_1,
                          color: context.cvColors().borderSubtle),
                      borderRadius: BorderRadius.circular(MSXUIConstants.px_8)),
                  child: Obx((){
                    MSXRemittanceModel? remittanceModel =
                        _mController.bankCard.value;
                    if (remittanceModel == null) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            context.l10n().msx_pay_select_pay_method,
                            style: context.cvColors().textFirst.s14W500,
                          ),
                          SvgPicture.asset(
                            context.assetNoDark(
                                MsximageAsset.assetSvgMsxJupayCategoryDropdown),
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst, BlendMode.srcIn),
                          ),
                        ],
                      );
                    } else {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "${getNick(remittanceModel.cardBrand ?? "")} ${remittanceModel.cardNum}",
                                  style: context.cvColors().textFirst.s14W500,
                                ),
                                const SizedBox(
                                  height: MSXUIConstants.px_2,
                                ),
                                Text(
                                  remittanceModel.currency ?? "",
                                  style: context.cvColors().textThird.s12W400,
                                ),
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
                      );
                    }
                  }),
                ),
                onTap: (){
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
                        return const SafeArea(
                          child: MSXJpRemittancePaymentType(),
                        );
                      }).then((value){
                  });
                },
              ),
              const SizedBox(height: MSXUIConstants.px_16,),
              if (_mController.bankCard.value != null) _buildOrderInfo(),
              const Expanded(child: SizedBox()),
              SliderButton(
                text: context.l10n().msx_pay_form_slide_to_confirm_payment,
                enabled: _mController.bankCard.value != null,
                controller: _actionSliderController,
                onSlideCompleteAdvanced: (controller) async{
                  controller.success(expanded: true, highlighted: false);
                  _mController.createOrder(context, onSuccess: (onSuccess) {
                    controller.reset();
                  });
                },
              ),
              const SizedBox(
                height: MSXUIConstants.px_12,
              ),
            ],
          ).intoPadding(
              padding: const EdgeInsetsGeometry.only(
                  left: MSXUIConstants.commonPageMarginPro,
                  right: MSXUIConstants.commonPageMarginPro,
                  top: MSXUIConstants.px_12,)),
        ),
      ),
    );
  }

  String getNick(String type){
    if(type.toUpperCase()=="alipay".toUpperCase()){
      return  context.l10n().msx_pay_remittance_alipay;
    }else {
      return context.l10n().msx_pay_remittance_bank;
    }
  }

  Widget _buildOrderInfo() {
    return Container(
      child: Skeletonizer(
        enabled: _mController.isLoadConfirmOrder.value,
        child: Column(children: [
          _buildOrderItem(
              context.l10n().msx_pay_remittance_estimated_amount_received,
              '${_mController.quoteSell.value.fiatAmount} ${_mController.fiat.value.currency}',
              MSXUIConstants.px_12),
          _buildOrderItem(
              context.l10n().msx_pay_remittance_service_fee,
              '${_mController.quoteSell.value.fee} ${_mController.crypto.value.currency}',
              MSXUIConstants.px_12),
          _buildOrderItem(
              context.l10n().msx_pay_remittance_estimated_price,
              '1 ${_mController.crypto.value.currency} ≈ ${_mController.quoteSell.value.exchangeRate} ${_mController.fiat.value.currency}',
              MSXUIConstants.px_12),
          _buildOrderItem(
              context.l10n().msx_pay_remittance_payment_method,
              '${_mController.bankCard.value?.cardBrand == ALIPAYBRANK ? context.l10n().msx_pay_remittance_alipay : context.l10n().msx_pay_remittance_bank} ${_mController.bankCard.value?.cardNum}',
              MSXUIConstants.px_12),
          _buildOrderItem(
              context.l10n().msx_pay_remittance_payment_channel,
              '${_mController.channel.value.channel}',
              icon: _mController.channel.value.icon,
              MSXUIConstants.px_4),
        ]),
      ),
    );
  }

  Widget _buildOrderItem(String key, String value, double bottomHeight,
      {String? icon}) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomHeight),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            key,
            style: context.cvColors().textThird.s14W400,
          ),
          Row(
            children: [
              Visibility(
                visible: icon.isNotNullOrEmpty,
                child: SizedBox(
                  height: MSXUIConstants.px_16,
                  width: MSXUIConstants.px_16,
                  child: MSXJCNetWorkImage(
                    icon ?? '',
                    borderRadius: MSXUIConstants.px_4,
                  ),
                ),
              ),
              const SizedBox(
                width: MSXUIConstants.px_8,
              ),
              Text(
                value,
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
