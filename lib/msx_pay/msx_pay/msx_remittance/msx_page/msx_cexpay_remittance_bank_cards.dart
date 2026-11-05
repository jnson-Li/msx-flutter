import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_pay_order_record_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';

class MSXJpRemittanceBankCard extends StatefulWidget {
  const MSXJpRemittanceBankCard(this.type, {super.key, this.isManagerCard});

  final String? type;
  ///是否是对卡片的管理
  final bool? isManagerCard;

  @override
  State<MSXJpRemittanceBankCard> createState() => MSXJpRemittanceBankCardState();
}

class MSXJpRemittanceBankCardState extends State<MSXJpRemittanceBankCard> {
  late MSXJpRemittanceController _mController;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXJpRemittanceController>()) {
      _mController = Get.find<MSXJpRemittanceController>(); // 若未懒加载
    }else{
      _mController=Get.put(MSXJpRemittanceController());
    }
  }
  @override
  void dispose() {
    super.dispose();
    Future.delayed(Duration.zero, () {
      if (widget.type == ALIPAY) {
        _mController.isLoadAlipay.value = true;
      } else {
        _mController.isLoadBank.value = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.isManagerCard == true
        ? Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_pay_remiitance_manager_cards.format([
          (widget.type == ALIPAY
              ? context.l10n().msx_pay_remittance_alipay
              : context.l10n().msx_pay_remittance_bank)
        ]),
      ),
      body: Container(
        child: _buildBody(),
        padding: const EdgeInsetsDirectional.symmetric(
            horizontal: MSXUIConstants.commonPageMarginPro),
      ),
    )
        : _buildMainWidget();
  }

  Widget _buildMainWidget(){
    return LifecycleWrapper(
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(
            () => Container(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
          child: Column(
            children: [
              const Center(
                child: MSXCommonDialogHeaderWidget(),
              ),
              const SizedBox(
                height: MSXUIConstants.px_14,
              ),
              Row(
                children: [
                  GestureDetector(
                    child: Container(
                      width: MSXUIConstants.px_24,
                      height: MSXUIConstants.px_24,
                      child: SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxJupayArrowLast),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn),
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(width: MSXUIConstants.px_16,),
                  Text(
                    context.l10n().msx_remittance_select_card.format([
                      (widget.type == ALIPAY
                          ? context.l10n().msx_pay_remittance_alipay
                          : context.l10n().msx_pay_remittance_bank)
                    ]),
                    style: context.cvColors().textFirst.s18W600,
                  ),
                  const Expanded(child: SizedBox()),
                  InkWell(
                      onTap: () {
                        context.push(
                            '${MSXPayRouterManifest.MSXPayRemittanceBandCardsPage}?type=${widget.type}&isManagerCard=1');
                      },
                      child: SvgPicture.asset(
                        context.assetNoDark(
                            MsximageAsset.assetSvgMsxJupayBankCardEdit),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn),
                      )),
                ],
              ),
              const SizedBox(
                height: MSXUIConstants.px_8,
              ),
              Expanded(child: _buildBody()),
            ],
            mainAxisSize: MainAxisSize.min,
          ),
          height:
              MSXUIConstants.px_256 * 2 + MediaQuery.of(context).padding.bottom,
        ),
      ),
    );
  }

  Widget _buildBody(){
    if(widget.type==ALIPAY&&_mController.isLoadAlipay.value){
      return  _shimmerWidget();
    }else if(widget.type==BANK&&_mController.isLoadBank.value){
      return  _shimmerWidget();
    }else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_mController.bankCards.isEmptyOrNull)
            Expanded(
                child: Container(
                  child: _buildNoDataWidget(),
                  width: double.infinity,
                )),
          const SizedBox(height: MSXUIConstants.px_24,),
          if (_mController.bankCards.isNotEmpty)
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                child: ListView.separated(
                  itemCount: _mController.bankCards.length,
                  itemBuilder: ((context, index) {
                    return _buildPaymentCollection(index);
                  }),
                  separatorBuilder: (BuildContext context, int index) {
                    return const SizedBox(
                      height: MSXUIConstants.px_16,
                    );
                  },
                ),
                removeTop: true,
              ),
            ),
          MSXCommonButton(
            widget.type == ALIPAY
                ? context.l10n().msx_pay_remiitance_add_alipay
                : context.l10n().msx_pay_remittance_add_bank,
            enableBackgroundColor: context.cvColors().main,
            enableTextColor: context.cvColors().white,
            enable: true,
            onTap: () {
              context
                  .push(
                '${MSXPayRouterManifest.MSXPayRemittanceAddBankCard}?type=${widget.type}',
              )
                  .then((value) {
                if (value == true) {
                  _mController.getBankCards(widget.type).then((value) {
                    ///这种方式刷新UI存在问题，最好局部刷新
                    if (value == true) {
                      setState(() {});
                    }
                  });
                }
              });
            },
          ),
          const SizedBox(height: MSXUIConstants.px_12,),
          SizedBox(
            height: MediaQuery.of(context).padding.bottom,
          ),
        ],
      );
    }
  }

  ///构建收款渠道
  Widget _buildPaymentCollection(int index) {
    var bankCard = _mController.bankCards[index];
    return  InkWell(
      onTap: (){
        if (widget.isManagerCard == true) {
          return;
        }
        _mController.changeBankcard(index);
        context.popHybrid(_mController.bankCard.value);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.commonPageMarginPro,
          vertical: MSXUIConstants.commonPageMarginPro,
        ),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
            border: Border.all(
              color: widget.isManagerCard != true &&
                      _mController.bankCard.value?.id == bankCard.id
                  ? context.cvColors().borderInput
                  : context.cvColors().borderSubtle, // 边框颜色
              width: 1.0, // 边框宽度
            )),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${bankCard.lastName} ${bankCard.firstName}', style: context
                    .cvColors()
                    .textFirst
                    .s14W500
                    .copyWith(height: 1.4),),
                Text('${bankCard.cardNum}', style: context
                    .cvColors()
                    .textThird
                    .s12W400
                    .copyWith(height: 1.3),),
              ],
            ),
            Expanded(child: Container()),
            if (widget.isManagerCard == true)
              InkWell(
                onTap: (){
                  context.push('${MSXPayRouterManifest
                      .MSXPayRemittanceAddBankCard}?type=${widget.type}',
                      extra: bankCard);

                },
                child: Padding(
                  padding: const EdgeInsetsGeometry.only(left: MSXUIConstants.px_12,),
                  child: Text(context.l10n().msx_pay_remittance_edit, style: context
                      .cvColors()
                      .textFirst
                      .s14W500,),
                ),
              ),
              InkWell(
                onTap: (){
                  showBasicDialog(
                      iconWidget: SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxJupayDialogWaring),
                        width: 44,
                        height: 44,
                      ),
                      content: context.l10n().msx_pay_remittance_del_card_hint .format([widget.type ==ALIPAY ? context.l10n().msx_pay_remittance_alipay :context.l10n().msx_pay_remittance_bank]),
                      negativeText:context.l10n().cancel,
                      positiveText: context.l10n().confirm,
                      positiveOnPressed: (){
                        context.popHybrid();
                        _mController
                          .delBankCard(bankCard.id, index)
                          .then((value) {
                        if (value == true) {
                          XCMToast.message(context.l10n().delete_success);
                          ///这种刷新UI的方式存在一些问题，最好做成局部刷新
                          setState(() {});
                        }
                      });
                    },
                      context: context);
                },
                child: Padding(padding: const EdgeInsetsGeometry.symmetric(
                  horizontal: MSXUIConstants.px_12,),
                  child: Text(context.l10n().msx_pay_remittance_del, style: context
                      .cvColors()
                      .textFirst
                      .s14W500,),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataWidget() {
    return Column(
      children: [
        const SizedBox(
          height: 125,
        ),
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsNoDataNew),
          width: 56,
          height: 56,
          fit: BoxFit.fill,
        ),
        const SizedBox(
          height: 8,
        ),
        Text(widget.type==ALIPAY?context.l10n().msx_pay_remittance_add_alipay_hint:context.l10n().msx_pay_remittance_add_bank_hint,
            style: context
                .cvColors()
                .textSecond
                .s14W400),
        const Expanded(child: SizedBox()),
      ],
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _mController.getBankCards(widget.type);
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

  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 5; i++) {
      list.add(const MSXPayTransactionShimmerWidget());
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
      child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: list.intoColumn()),
    );
  }
}


