import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_savo/msx_model/msx_cexpay_savo_model.dart';

typedef SavoPaySelectIndexCallBack = Function(dynamic model);

Future showSavoFiatList(BuildContext context,String type, MSXSavoCrypto selectModel,
    List<MSXSavoCrypto> fiats, SavoPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXSavoFiatListSearch(
            selectModel: selectModel,type:type,list: fiats,title: context.l10n().choose_fiat_currency , callBack: callBack,isIcon: false,);
      });
}

Future showSavoCryptoist(BuildContext context,String type, MSXSavoCrypto selectModel,
    List<MSXSavoCrypto> fiats, SavoPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXSavoFiatListSearch(
            selectModel: selectModel,type:type, list: fiats,title: context.l10n().select_cryptos, callBack: callBack,isIcon: true,);
      });
}

// ignore: must_be_immutable
class MSXSavoFiatListSearch extends StatefulWidget {
  dynamic selectModel;
  List<dynamic> list;

  SavoPaySelectIndexCallBack callBack;
  String title;
  bool isIcon;
  String type;
  MSXSavoFiatListSearch(
      {super.key,
      required this.selectModel,
      required this.list,
      required this.title,
  required this.type,
      required this.callBack,
      required this.isIcon,
      });

  @override
  State<StatefulWidget> createState() {
    return MSX_SavoFiatListSearch();
  }
}

class MSX_SavoFiatListSearch extends State<MSXSavoFiatListSearch> {
  List<dynamic>? searchFiats;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * (widget.type==REMITTANCE?0.4:0.9),
      child: Padding(
        padding:  EdgeInsets.only(left: MSXUIConstants.px_16,right:  MSXUIConstants.px_16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              alignment: Alignment.center,
              child: SizedBox(
                height: 12.0,
                child:SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
           Container(
             width: double.infinity,
             alignment: Alignment.centerLeft,
             height: 48,
             child: Text(widget.title,style:context.cvColors().textFirst.s18W700),
           ),
            Expanded(
                child:  ListView(
                children: getFiatList(),
              ),
            )
          ],
        ),
      ),
    );
  }

  List<Widget> getFiatList() {
    if (searchFiats == null) {
      List<Widget> list =
          widget.list.map((e) => getWidget(widget.selectModel, e)).toList();

      return list;
    } else {
      List<Widget> list =
          searchFiats!.map((e) => getWidget(widget.selectModel, e)).toList();
      return list;
    }
  }

  Widget getWidget(dynamic select, dynamic model) {
    return InkWell(
      onTap: () {
        widget.callBack(model);
        context.pop();
      },
      child: SizedBox(
        height: 56.0,
        child: Row(
          children: [
            getContent(model),
            const SizedBox(
              width: 8,
            ),
            getText(model),
            getSelectArrow(model)
          ],
        ),
      ),
    );
  }

  Widget getSelectArrow(dynamic model) {
    var select = false;
    select = model == widget.selectModel;
    return select ?  Expanded(

      child: Align(
        alignment: Alignment.centerRight,
        child: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxWalletsWalletCryptoSelect,
        noDark: true),
        colorFilter: ColorFilter.mode(
        context.cvColors().textFirst, BlendMode.srcIn),
        ),
      ),
    )
        : const SizedBox();
  }

  Widget getText(dynamic model) {
    String text = model.currency ?? "";
    return Text(
      text,
      style: context.h2().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.medium),
    );
  }

  Widget getContent(dynamic model) {
    if (!widget.isIcon) {
      return getIcons(model);
    } else {
      String imageUrl = model.iconUrl ?? "";

      return SizedBox(
        width: MSXUIConstants.px_28,
        height: MSXUIConstants.px_28,
        child: MSXJCNetWorkImage(
          imageUrl,
          placeholderWidget: Container(
            width: MSXUIConstants.px_28,
            height: MSXUIConstants.px_28,
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: const BorderRadius.all(Radius.circular(14))),
          ),
        ),
      );
    }
  }


  Color getWigetColor(MSXSavoCrypto model) {
    String? colorCode = model.colorCode;
    if (colorCode.isNullOrEmpty) {
      return context.cvColors().inputBackground;
    }
    return MSXColorExt.fromHex(colorCode??'');
  }

  Widget getIcons(MSXSavoCrypto model){
    return Container(
      width: MSXUIConstants.px_28,
      height: MSXUIConstants.px_28,
      decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          color: getWigetColor(model)),
      child: Center(
        child: Text(
          maxLines: 1,
          model.symbol??'',
          style: context.h4().copyWith(color: context.cvColors().textWhite,fontWeight: MSXFontWeightXT.w700),
        ),
      ),
    );
  }

}
