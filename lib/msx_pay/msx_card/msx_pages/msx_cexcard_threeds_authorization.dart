import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCardThreedsAuthorization extends StatefulWidget {

  final String cardId;
  final String actionNo;
  final String transactionAmount;
  final String transactionCurrency;
  final String merchantName;
  final String transactionTime;
  final String cardNumber;

  const MSXCardThreedsAuthorization({
    Key? key,
    required this.cardId,
    required this.actionNo,
    required this.transactionAmount,
    required this.transactionCurrency,
    required this.merchantName,
    required this.transactionTime,
    required this.cardNumber,
  }) : super(key: key);
  @override
  State<MSXCardThreedsAuthorization> createState() =>
      MSX_JuCardThreedsAuthorizationState();
}

class MSX_JuCardThreedsAuthorizationState
    extends State<MSXCardThreedsAuthorization> {



  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          backIconShow: false,
          title: context.l10n().msx_card_trade_authorization,
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(
                height: MSXUIConstants.px_24,
              ),
              Container(
                padding: const EdgeInsets.all(MSXUIConstants.px_8),
                decoration: BoxDecoration(
                  color: context.cvColors().orangeA10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxJucardTradeHintIcon,noDark: true)),
                    const SizedBox(width: MSXUIConstants.px_8,),
                    Expanded(child: Text(context.l10n().msx_card_trade_authorization_hint,style: context.cvColors().orange.s12W400,))
                  ],
                ),
              ),
              const SizedBox(
                height: MSXUIConstants.px_24,
              ),
              _buildContent(context.l10n().msx_card_transaction_time,DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMicrosecondsSinceEpoch(widget.transactionTime.toInt()*1000))),
              _buildContent(context.l10n().msx_card_merchant_name,widget.merchantName),
              _buildContent(context.l10n().msx_card_order_amount, '${widget.transactionAmount} ${widget.transactionCurrency}'),
              _buildContent(context.l10n().msx_card_card_number, widget.cardNumber),
              const SizedBox(
                height: MSXUIConstants.px_22,
              ),

              Expanded(child: Container()),
              const MSXCommonDividerLine(),
              const SizedBox(height: MSXUIConstants.px_8,),
              _buildBottomButton(),
              const SizedBox(height: MSXUIConstants.px_8,),
            ],
          ),
        ));
  }

  ///构建底部button
  Widget _buildBottomButton(){
    return Row(children: [
      Expanded(
        child: MSXCommonButton(
          context.l10n().msx_card_deny,

          textStyle:context.cvColors().textFirst.s16W700,
            enableBackgroundColor:context.cvColors().bgSecond,
          onTap: (){
            _startThreeDS(false,widget.cardId,widget.actionNo);
          },
        ),
      ),
      const SizedBox(width: MSXUIConstants.px_10,),
      Expanded(
        child: MSXCommonButton(
            context.l10n().confirm,
            textStyle:context.cvColors().textInverseMain.s14W600,
          enableBackgroundColor: context.cvColors().textWarning,
          onTap: (){
            _startThreeDS(true,widget.cardId,widget.actionNo);
          },
        ),
      ),
    ],).intoPadding(padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro));
  }

  ///功能content
  Widget _buildContent(String key, String? value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          key,
          style: context.cvColors().textThird.s14W500,
        ),
        Text(
          value??'',
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    ).intoPadding(
        padding: const EdgeInsets.symmetric(
            vertical: MSXUIConstants.px_12,
            horizontal: MSXUIConstants.commonPageMarginPro));
  }


  void _startThreeDS(bool isSure,String cardId,String actionNo){
    MSXLoading.show();
    MSXCardRepository().response3DS(cardId,actionNo,isSure).then((value){
      MSXLoading.dismiss();
      if(value??false){
        XCMToast.success(context.l10n().success);
        context.popHybrid();
      }else{
        XCMToast.error(context.l10n().local_auth_not_recognized);
      }
    });
  }

}
