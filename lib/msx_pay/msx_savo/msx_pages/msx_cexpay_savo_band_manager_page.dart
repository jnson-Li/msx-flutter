import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_savo/msx_controller/msx_cexpay_savo_deposit_controller.dart';

class MSXPaySavoBankManager extends StatefulWidget {
  final int? channelId;
  final String? currency;
  final bool? isSheet;

  const MSXPaySavoBankManager({super.key, this.channelId, this.currency, this.isSheet});

  @override
  State<MSXPaySavoBankManager> createState() => MSXJuPaySavoBankManagerState();
}

class MSXJuPaySavoBankManagerState extends State<MSXPaySavoBankManager> {

  final MSXPaySavoDepositController _controller =
      Get.find<MSXPaySavoDepositController>();

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.setEdit(widget.isSheet != true);
    });
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isSheet == true) {
      return Obx(() => LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent,
          child: SafeArea(child: _buildContent())));
    }
    return Obx(()=> Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().msx_pay_krw_manageBankCards,
        ),
        body: LifecycleWrapper(
            onLifecycleEvent:_onLifecycleEvent,
            child: SafeArea(child: _buildContent())),
      ),
    );
  }

  Widget _buildSheetTitle() {
    return Column(
      children: [
        const Center(
          child: MSXCommonDialogHeaderWidget(),
        ),
        const SizedBox(
          height: MSXUIConstants.px_14,
        ),
        Row(
          children: [
            Text(
              context.l10n().msx_pay_krw_select_payment_bank,
              style: context.cvColors().textFirst.s18W600,
            ),
            const Expanded(child: SizedBox()),
            InkWell(
                onTap: () {
                  context.push(
                      '${MSXPayRouterManifest.MSXPaySavoBankCard}?channelId=${widget.channelId}&currency=${widget.currency}').then((_){
                    _controller.setEdit(false);
                  });
                },
                child: SizedBox(
                  width: MSXUIConstants.px_24,
                  height: MSXUIConstants.px_24,
                  child: SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxJupayBankCardEdit),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                )),
          ],
        ),
        const SizedBox(
          height: MSXUIConstants.px_8,
        ),
      ],
    );
  }

  Widget _buildContent(){
    if(_controller.savoBankCards.isEmptyOrNull){
      return Container(
          height: widget.isSheet == true
              ? MediaQuery.of(context).size.height * 0.75
              : double.infinity,
          padding: EdgeInsets.only(
              left: MSXUIConstants.commonPageMarginPro,
              right: MSXUIConstants.commonPageMarginPro,
              bottom: kJCScreenUtil.sheetBottomPadding),
          child: Column(
            mainAxisSize:
                widget.isSheet == true ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if(widget.isSheet==true)
                _buildSheetTitle(),
              Expanded(child: MSXEmptyDataWidget(prompt: context.l10n().msx_pay_empty_bank_card_tip,)),
              _buildBottomButton(),
            ],
          ));
    }else{
      return Container(
          height: widget.isSheet == true
              ? MediaQuery.of(context).size.height * 0.75
              : double.infinity,
          padding: EdgeInsets.only(
          top: MSXUIConstants.px_12,
          left: MSXUIConstants.commonPageMarginPro,
          right: MSXUIConstants.commonPageMarginPro,
          bottom:  kJCScreenUtil.sheetBottomPadding),
          child: Column(
            mainAxisSize:
                widget.isSheet == true ? MainAxisSize.min : MainAxisSize.max,
            children: [
              if (widget.isSheet == true) _buildSheetTitle(),
              Expanded(
                  child: ListView.builder(
                      itemCount: _controller.savoBankCards?.length,
                      itemBuilder: (context, index) {
                        return _buildBankCard(index);
                      })),
              _buildBottomButton()
            ],
          ));
    }
  }
 Widget _buildBottomButton(){
    return MSXCommonButton(
      context.l10n().msx_pay_krw_addCard,
      enableBackgroundColor: context.cvColors().main,
      enableTextColor: context.cvColors().black,
      onTap: () {
        _controller.getBindCardUrl(context);
      },
    );
 }

  Widget _buildBankCard(int index) {
    var savoBankCard = _controller.savoBankCards?[index];
    bool canCheck=savoBankCard?.currency==_controller.fiat.value.currency;
    var selector = _controller.savoBankCard.value?.id== savoBankCard?.id;
    return InkWell(
      onTap: (){
        if (widget.isSheet != true) {
          return;
        }
        if(canCheck){
          _controller.setBankCard(savoBankCard);
          context.popHybrid();
        }
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: MSXUIConstants.commonPageMarginPro),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.commonPageMarginPro),
          alignment: Alignment.center,
          height: MSXUIConstants.px_57,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
              border: Border.all(
                  width: 1,
                  color: widget.isSheet == true && selector
                      ? context.cvColors().borderInput
                      : context.cvColors().borderSubtle)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${context.l10n().msx_pay_savo_debit_card} ${savoBankCard?.cardNum}',
                style:canCheck? context.cvColors().textFirst.s16W500:context.cvColors().textDisable.s16W500,
              ),
              if (widget.isSheet == true)
                Text(
                  '${savoBankCard?.currency}',
                  style: canCheck?context.cvColors().textThird.s14W400:context.cvColors().textDisable.s14W400,
                ),
              if (widget.isSheet != true)
                InkWell(
                    onTap: () {
                      showBasicDialog(
                          iconWidget: SvgPicture.asset(
                            context.assetNoDark(MsximageAsset.assetSvgMsxJupayDialogWaring),
                            width: 44,
                            height: 44,
                          ),
                          title: context.l10n().msx_pay_savo_del_bank_card,
                          content:
                              '${context.l10n().msx_pay_savo_del_bank_card_content.format([
                                '(${savoBankCard?.cardNum ?? ''})'
                              ])}',
                          contentIsCenter: true,
                          negativeText:context.l10n().cancel,
                          positiveText: context.l10n().confirm,
                          positiveOnPressed: (){
                            context.popHybrid();
                            _controller.delBankCard(savoBankCard?.id,index);
                          },
                          context: context);
                    },
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxJupayJuPayCardDel),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ))
            ],
          ),
        ),
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _controller.requestBankCardList(false);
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
