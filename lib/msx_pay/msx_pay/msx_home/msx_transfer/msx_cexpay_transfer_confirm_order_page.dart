import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_clean_event.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/slider_button/slider_button.dart';
import 'package:msx/msx_widgets/slider_button/src/action_slider_widget.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart';

class MSXPayTransferConfirmOrderPage extends StatefulWidget{
  final MSXPayEnterAmountPageArgs? enterAmoutPageArgs;

  const MSXPayTransferConfirmOrderPage({Key? key, required this.enterAmoutPageArgs})
      : super(key: key);
  @override
  State<MSXPayTransferConfirmOrderPage> createState() => MSXJuPayTransferConfirmOrderPageState();
}

class MSXJuPayTransferConfirmOrderPageState extends State<MSXPayTransferConfirmOrderPage> {
  final networkRepository = MSXPayRepository();
  ///密码错误
  final psdError = 'OTC_JU_PAY_007';

  ///账号冻结
  final accountFreeze = 'OTC_JU_PAY_006';
  late MSXPayHomeController payHomeController;
  final GlobalKey<MSXPayPasswordState> payPasswordkey =
  GlobalKey<MSXPayPasswordState>();
  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXPayHomeController>()) {
      payHomeController=Get.find<MSXPayHomeController>();
    } else {
      payHomeController= Get.put(MSXPayHomeController());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().msx_pay_confirm_pay),
      body: MSXPayCommonSafeAreaPadding(
          isSupportIOSBottomPadding: true,
        top: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: MSXUIConstants.px_40,),
            Text(context.l10n().msx_pay_form_payment_amount,style: context.cvColors().textFirst.s14W400,),
            const SizedBox(height: MSXUIConstants.px_8,),
            AutoSizeText(
              maxLines: 1,
              minFontSize: 8,
              '${widget.enterAmoutPageArgs?.transferBy?.amount??'0.0'} ${widget.enterAmoutPageArgs?.transferBy?.crypto??'USDT'}',style: context.cvColors().textFirst.s64W500,),
            const SizedBox(height: MSXUIConstants.px_8,),
            Text('≈ ${widget.enterAmoutPageArgs?.transferBy?.convertAmount??'0.0'}',style: context.cvColors().textThird.s14W400,),
            const SizedBox(height: MSXUIConstants.px_32,),
            Expanded(child: _buildPaymentContent()),
            SliderButton(height: MSXUIConstants.px_52,text: context.l10n().msx_pay_form_slide_to_confirm_payment,
                onSlideCompleteAdvanced: (controller) async {
                  controller.reset();
                  _handlerPayment(controller);
                })
          ],
        )),
      );
  }


  void _handlerPayment(ActionSliderController _controller){
    showPayPassword(context,payPasswordkey, (code){
      if (widget.enterAmoutPageArgs?.fromType ==
          MSXPayEnterAmountFromType.scanPay) {
        // 使用QR 的currency 就需要限制用户 不选择操作;
        _createScanQRPaymentOrder(
            widget.enterAmoutPageArgs?.qrCodeResult?.qrcodeId ?? '',
            widget.enterAmoutPageArgs?.transferBy?.crypto ?? 'USDT',
            widget.enterAmoutPageArgs?.transferBy?.amount??'',
            code,
            null);
      } else {
        _createTransferOrder(
            widget.enterAmoutPageArgs?.userInfo?.userId ?? -1,
            widget.enterAmoutPageArgs?.transferBy?.crypto ?? 'USDT',
            widget.enterAmoutPageArgs?.transferBy?.amount??'',
            code,
            null,
            recipientType: widget.enterAmoutPageArgs?.transferBy?.recipientType ?? 3);
      }
    });
  }
  void _createScanQRPaymentOrder(String QRCodeId, String currency,
      String amount, String paymentPin, String? remark) async {

    final result = await networkRepository
        .createScanPayOrder(
      qrcodeId: QRCodeId,
      currency: currency,
      amount: amount,
      paymentPin: paymentPin,
      apiErrorHandler: (error) {
        return _handlerInputPwd(error.message);
      },
    )
        .onError((error, stackTree) {
      return null;
    });
    if (result != null) {
      Navigator.popUntil(context, (route) {
        return route.settings.name == MSXPayRouterManifest.msxPayHome;
      });
      eventBus.fire(MSXPayCleanEvent(true, MSX_PAY_HOME_TRANSFER),sticky: true);
      payHomeController.pullDownRequestData();
      context.push(MSXPayRouterManifest.MSXPayTransferRecordInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(
              transaction: result, isBackHome: true));
    }
  }



  void _createTransferOrder(int toUserId, String currency, String amount,
      String paymentPin, String? remark,
      {int recipientType = 3}) async {
    final result = await networkRepository
        .createTransferOrder(
      toUserId: toUserId,
      currency: currency,
      amount: amount,
      paymentPin: paymentPin,
      recipientType: recipientType,
      apiErrorHandler: (error) {
        return _handlerInputPwd(error.message);
      },
    )
        .onError((error, stackTree) {
      return null;
    });
    // MSXLoading.dismiss();
    if (result != null) {
      Navigator.popUntil(context, (route) {
        return route.settings.name == MSXPayRouterManifest.msxPayHome;
      });
      eventBus.fire(MSXPayCleanEvent(true, MSX_PAY_HOME_TRANSFER));
      payHomeController.pullDownRequestData();
      context.push(MSXPayRouterManifest.MSXPayTransferRecordInfoPage,
          extra: MSXPayTransactionRecordInfoArgs(
              transaction: result, isBackHome: true));
    }
  }

  ///处理输入密码错误情况
  bool _handlerInputPwd(String code) {
    //支付密码错误
    if (code == psdError) {
      payPasswordkey.currentState?.showErrorMsg(context.l10n().msx_pay_input_pwd_error_hint);
      return true;
    }
    //冻结
    else if (code == accountFreeze) {
      payPasswordkey.currentState?.closePayDialog();
      payHomeController.isFrozen = true;
      showBasicDialog(
        title: context.l10n().msx_pay_account_frozen,
        content: context.l10n().msx_pay_account_frozen_24h,
        positiveText: context.l10n().jc_i_know,
        positiveOnPressed: () =>
            context.popUntil(MSXPayRouterManifest.msxPayHome),
        context: context,
      );
      return true;
    }else{
      payPasswordkey.currentState?.closePayDialog();
    }
    return false;
  }
  /**
   * 构建支付内容
   */
  Widget _buildPaymentContent(){
    return Column(
      children: [
        _buildPaymentItem(context.l10n().msx_pay_user_nickname,'${widget.enterAmoutPageArgs?.userInfo?.nickName??''}'),
        const SizedBox(height: MSXUIConstants.commonPageMarginPro,),
        _buildPaymentItem('JU UID','${widget.enterAmoutPageArgs?.userInfo?.userId??''}'),
        const SizedBox(height: MSXUIConstants.commonPageMarginPro,),
        Container(
          padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_8,horizontal: MSXUIConstants.px_12),
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.0),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxJupayInfo, noDark: true),
                  width: 15,
                  height: 15,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: MSXUIConstants.px_4,),
              Expanded(
                child: Text(
                  context.l10n().msx_pay_verify_receiver_info,style: context.cvColors().textFirst.s12W400,),
              )
            ],),
        )
      ],
    );
  }


  Widget _buildPaymentItem(String key,String value){
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
      Text(key,style: context.cvColors().textThird.s14W400,),
      Text(value,style: context.cvColors().textFirst.s14W500)
    ],);
  }

}