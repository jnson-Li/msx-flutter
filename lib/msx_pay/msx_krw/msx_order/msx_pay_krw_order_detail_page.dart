import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_arg/msx_pay_order_arg.dart';
import 'package:msx/msx_pay/msx_krw/msx_controller/msx_pay_krw_controller.dart';

class MSXPayKrwOrderDetail extends StatefulWidget {
  final String txId;
  final String channelCode;
  final MSXPayOrderRecordInfoArgs? args;

  const MSXPayKrwOrderDetail(this.txId, this.channelCode, this.args,
      {super.key});

  @override
  State<MSXPayKrwOrderDetail> createState() => MSX_PayKrwOrderDetailState();
}

class MSX_PayKrwOrderDetailState extends State<MSXPayKrwOrderDetail> {
  late MSXPayKrwController _MSXPayKrwController;
  bool isFinishControler = false;

  @override
  void initState() {
    if (Get.isRegistered<MSXPayKrwController>()) {
      _MSXPayKrwController = Get.find<MSXPayKrwController>();
    } else {
      _MSXPayKrwController = Get.put(MSXPayKrwController());
      isFinishControler = true;
    }

    super.initState();
  }

  @override
  void dispose() {
    _MSXPayKrwController.isLoadOrderDetail.value = true;
    if (isFinishControler) {
      Get.delete<MSXPayKrwController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().jupay_savo_order_details,
      ),
      body: _buildOrderDetail(),
    );
  }

  Widget _buildOrderDetail() {
    return LifecycleWrapper(
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(
        () => SafeArea(
          child: SizedBox(child: Column(
            children: [
              Expanded(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Center(child: Text(context.l10n().jupay_deposit_payamount)),
                    const SizedBox(
                      height: MSXUIConstants.px_8,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                              child: Center(child: Skeletonizer(
                                enabled:
                                _MSXPayKrwController.isLoadOrderDetail.value,
                                child: AutoSizeText(
                                  '${_MSXPayKrwController.krwOrderDetail.value?.fiatAmount} ${_MSXPayKrwController.krwOrderDetail.value?.fiat}',
                                  style: context
                                      .cvColors()
                                      .textFirst
                                      .s28W600
                                      .copyWith(
                                      fontSize: 64,
                                      fontWeight: FontWeight.w500,
                                      height: 1),
                                  maxFontSize: 64,
                                  maxLines: 1,
                                ),
                              ),)),
                        if (_MSXPayKrwController.isLoadOrderDetail.value !=
                              true)
                            InkWell(
                              onTap: () {
                                _MSXPayKrwController.copy(context,
                                    '${_MSXPayKrwController.krwOrderDetail.value?.fiatAmount ?? '0'}');
                              },
                              child: Padding(
                                padding: const EdgeInsetsDirectional.symmetric(
                                    horizontal: MSXUIConstants.px_6),
                                child: SvgPicture.asset(
                                  context.asset(
                                    MsximageAsset.assetSvgMsxJupayCopy,
                                  ),
                                  colorFilter: ColorFilter.mode(
                                      context.cvColors().textFirst,
                                      BlendMode.srcIn),
                                ),
                              ),
                            )
                        ],
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_8,
                    ),
                    Center(
                      child: Skeletonizer(
                        enabled: _MSXPayKrwController.isLoadOrderDetail.value,
                        child: Text(context.l10n().jupay_deposit_krw_payment_countdown.format(['${_MSXPayKrwController.getMinute(_MSXPayKrwController.countDown.value)}:${ _MSXPayKrwController.getSecond(_MSXPayKrwController.countDown.value)}']),style: context.cvColors().textWarning.s14W400,),
                      ),
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_32,
                    ),
                    _buildPaymentInfo(),
                    const SizedBox(
                      height: MSXUIConstants.px_20,
                    ),
                    _buildPaymentCollectInfo(),
                    const SizedBox(
                      height: MSXUIConstants.px_20,
                    ),
                    _buildBankDes(),
                  ],
                ),
              ),
              _buildBottomButton(),
            ],
          ),width: double.infinity,).intoPadding(
              padding: EdgeInsets.only(
                  top: MSXUIConstants.px_40,
                  left: MSXUIConstants.commonPageMarginPro,
                  right: MSXUIConstants.commonPageMarginPro,
                  bottom:kJCScreenUtil.sheetBottomPadding)),
        ),
      ),
    );
  }


  /**
   * 付款信息
   */
  Widget _buildPaymentInfo() {
    return Skeletonizer(
      enabled: _MSXPayKrwController.isLoadOrderDetail.value,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().jupay_deposit_order_info,
            style: context.cvColors().textFirst.s12W500,
          ),
          const SizedBox(
            height: MSXUIConstants.px_16,
          ),
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().jupay_deposit_quantity,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  Text(
                    '${_MSXPayKrwController.krwOrderDetail.value?.cryptoAmount ?? '--'} ${_MSXPayKrwController.krwOrderDetail.value?.crypto ?? '--'}',
                    style: context.cvColors().textFirst.s14W500,
                  )
                ],
              ),
              const SizedBox(
                height: MSXUIConstants.px_16,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().jupay_deposit_payment_bank,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_MSXPayKrwController.krwOrderDetail.value?.payMethod?.name ?? '--'}',
                        style: context.cvColors().textFirst.s14W500,
                      ),
                      const SizedBox(
                        height: MSXUIConstants.px_2,
                      ),
                      Text(
                        '${_MSXPayKrwController.krwOrderDetail.value?.payMethod?.bankAccount ?? '--'} ${_MSXPayKrwController.userAuth.value?.realName ?? '--'}',
                        style: context.cvColors().textThird.s12W400,
                      ),
                    ],
                  )
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /**
   * 收款信息
   */
  Widget _buildPaymentCollectInfo() {
    return Skeletonizer(
      enabled: _MSXPayKrwController.isLoadOrderDetail.value,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().jupay_deposit_payment_information,
            style: context.cvColors().textFirst.s12W500,
          ),
          const SizedBox(
            height: MSXUIConstants.px_16,
          ),
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().jupay_deposit_collection_bank,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  Expanded(
                      child: Text(
                        '${_MSXPayKrwController.krwOrderDetail.value?.receiptMethod?.name ?? '--'}',
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500,
                      )),
                  const SizedBox(
                    width: MSXUIConstants.px_8,
                  ),
                  InkWell(
                    onTap: () {
                      _MSXPayKrwController.copy(
                          context,
                          _MSXPayKrwController.krwOrderDetail.value
                              ?.receiptMethod?.name ??
                              '--');
                    },
                    child: SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxJupayCopy,
                      ),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  )
                ],
              ),
              const SizedBox(
                height: MSXUIConstants.px_16,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().jupay_deposit_collection_account,
                    style: context.cvColors().textThird.s14W400,
                  ),
                  Expanded(
                      child: Text(
                        '${_MSXPayKrwController.krwOrderDetail.value?.receiptMethod?.account ?? '--'}',
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500,
                      )),
                  const SizedBox(
                    width: MSXUIConstants.px_8,
                  ),
                  InkWell(
                    onTap: () {
                      _MSXPayKrwController.copy(
                          context,
                          _MSXPayKrwController.krwOrderDetail.value
                              ?.receiptMethod?.account ??
                              '--');
                    },
                    child: SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxJupayCopy,
                      ),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  )
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankDes() {
    TextStyle textStyle = context.cvColors().textSecond.s12W400;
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
            context.l10n().jupay_remittance_bank_instructions,
            style: context.cvColors().textFirst.s12W500,
          ),
          const SizedBox(
            height: MSXUIConstants.px_8,
          ),
          Text(
            context.l10n().jupay_deposit_krw_instruction_one,
            style: textStyle,
          ),
          Text(
            context.l10n().jupay_deposit_krw_instruction_two,
            style: textStyle,
          ),
          Text(
            context.l10n().jupay_deposit_krw_instruction_three,
            style: textStyle,
          ),
          Text(
            context.l10n().jupay_deposit_krw_instruction_four,
            style: textStyle,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Row(
      children: [
        Expanded(
            child: InkWell(
          onTap: () {
            _MSXPayKrwController.canelOrder(
                context, widget.txId, widget.channelCode, widget.args);
          },
          child: Container(
            height: MSXUIConstants.px_48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(999)),
            child: Text(
              context.l10n().jupay_deposit_cancel_order,
              style: context.cvColors().textFirst.s16W500,
            ),
          ),
        )),
        const SizedBox(
          width: MSXUIConstants.px_12,
        ),
        Expanded(
            child: InkWell(
          onTap: () {
            _MSXPayKrwController.confirmPay(
                context, widget.txId, widget.channelCode, widget.args);
          },
          child: Container(
            height: MSXUIConstants.px_48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(999)),
            child: Text(
              context.l10n().jupay_deposit_payment_complete,
              style: context.cvColors().textInverseMain.s16W500,
            ),
          ),
        )),
      ],
    ).intoPadding(padding: const EdgeInsets.only(top:MSXUIConstants.px_12,bottom:MSXUIConstants.px_12 ));
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _MSXPayKrwController.orderDetail(
            context, widget.txId, widget.channelCode, widget.args);
        _MSXPayKrwController.startTimer(context);
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        _MSXPayKrwController.canceTimer();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
