import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

typedef ThirdPaySelectIndexCallBack = Function(dynamic model);

Future showFiatList(BuildContext context, MSXPayFiatModel selectModel,
    List<MSXPayFiatModel> fiats, ThirdPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXThirdPayFiatListSearch(
            selectModel: selectModel, list: fiats,title: context.l10n().choose_fiat_currency , callBack: callBack);
      });
}

Future showCryptoist(BuildContext context, MSXPayCryptosModel selectModel,
    List<MSXPayCryptosModel> fiats, ThirdPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXThirdPayFiatListSearch(
            selectModel: selectModel, list: fiats,title: context.l10n().select_cryptos, callBack: callBack);
      });
}

// ignore: must_be_immutable
class MSXThirdPayFiatListSearch extends StatefulWidget {
  dynamic selectModel;
  List<dynamic> list;

  ThirdPaySelectIndexCallBack callBack;
  String title;
  MSXThirdPayFiatListSearch(
      {super.key,
      required this.selectModel,
      required this.list,
      required this.title,
      required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayFiatListSearch();
  }
}

class MSX_ThirdPayFiatListSearch extends State<MSXThirdPayFiatListSearch> {
  List<dynamic>? searchFiats;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: Padding(
        padding: const EdgeInsets.only(left: 20.0,right: 20.0),
        child: Column(
          children: [
            SizedBox(
              height: 16.0,
              child:SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
           SizedBox(
             height: 48,
             child: Center(
               child: Text(widget.title,style:context.font16().copyWith(
                 color: context.cvColors().textFirst,
                 fontWeight: FontWeight.w500
               ) ,),
             ),
           ),
            const SizedBox(height: 6,),
            Container(
              height: 36,
              child: MSXSearchBoxWidget(
                hintText: context.l10n().jc_search,
                onEditingComplete: (value) {
                  var list = [];

                  if (widget.list is List<MSXPayFiatModel>) {
                    list = widget.list.filter((element) {
                      return element.fiat
                              ?.toLowerCase()
                              .contains(value.toLowerCase()) ??
                          false;
                    }).toList();
                  }
                  if (widget.list is List<MSXPayCryptosModel>) {
                    list = widget.list.filter((element) {
                      return element.crypto
                              ?.toLowerCase()
                              .contains(value.toLowerCase()) ??
                          false;
                    }).toList();
                  }

                  setState(() {
                    searchFiats = list;
                  });
                },
                onCleanComplete: (value) {
                  setState(() {
                    searchFiats = null;
                  });
                },
              ),
            ),
            const SizedBox(height: 12,),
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
        height: 48.0,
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

    if ((model is MSXPayFiatModel) && (widget.selectModel is MSXPayFiatModel)) {
      select = model.fiat == widget.selectModel.fiat;
    }

    if ((model is MSXPayCryptosModel) && (widget.selectModel is MSXPayCryptosModel)) {
      select = model.crypto == widget.selectModel.crypto;
    }

    if (select) {
      return Expanded(
          child: Align(
        alignment: Alignment.centerRight,
        child: SvgPicture.asset(MsximageAsset.assetSvgMsxThirdFiatSearchBoxSelect),
      ));
    } else {
      return const SizedBox(
        width: 0,
        height: 0,
      );
    }
  }

  Widget getText(dynamic model) {
    String text = '';
    if (model is MSXPayFiatModel) {
      text = model.fiat ?? "";
    }
    if (model is MSXPayCryptosModel) {
      text = model.crypto ?? "";
    }
    return Text(
      text,
      style: context.h2().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.medium),
    );
  }

  Widget getContent(dynamic model) {
    if (model is MSXPayFiatModel) {
      return getIcons(model);
    } else {
      String imageUrl = model.imgUrl ?? "";

      return SizedBox(
        width: 24,
        height: 24,
        child: MSXJCNetWorkImage(
          imageUrl,
          placeholderWidget: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: const BorderRadius.all(Radius.circular(12))),
          ),
        ),
      );
    }
  }


  Color getWigetColor(MSXPayFiatModel model) {
    String colorCode = model.colorCode ?? "";
    if (colorCode.isEmpty) {
      return context.cvColors().inputBackground;
    }
    return MSXColorExt.fromHex(colorCode);
  }

  Widget getIcons(MSXPayFiatModel model){
    if(model.id==169){
      return SvgPicture.asset(width: 24,height: 24,MsximageAsset.assetSvgMsxThirdIcThirdPayZfb);
    }else{
     return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            color: getWigetColor(model)),
        child: Center(
          child: Text(
            model.symbol ?? '',
            style: context.h4().copyWith(color: context.cvColors().textWhite),
          ),
        ),
      );
    }
  }

}
