import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_funds_history/msx_model/msx_spot_funds_model.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

typedef ThirdPaySelectIndexCallBack = Function(dynamic model);

Future showFiatSelector(BuildContext context,String title, MSXPayFiatModelSelector selectModel,
    List<MSXPayFiatModelSelector> fiats, ThirdPaySelectIndexCallBack callBack) {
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
            title: title,selectModel: selectModel, list: fiats, callBack: callBack);
      });
}


Future showCryptoistSelctor(BuildContext context,String title, MSXPayCryptosModelSelector selectModel,
    List<MSXPayCryptosModelSelector> fiats, ThirdPaySelectIndexCallBack callBack) {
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
            title: title, selectModel: selectModel, list: fiats, callBack: callBack);
      });
}
Future showChannelSelector(BuildContext context,String title, MSXThirdPartyChannelModelSelector channel,
    List<MSXThirdPartyChannelModelSelector> channels, ThirdPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXThirdPayFiatListSearch(
          title: title, selectModel: channel, list: channels, callBack: callBack);
      });
}

// ignore: must_be_immutable
class MSXThirdPayFiatListSearch extends StatefulWidget {
  dynamic selectModel;
  String title;
  List<dynamic> list;

  ThirdPaySelectIndexCallBack callBack;

  MSXThirdPayFiatListSearch(
      {super.key,
      required this.selectModel,
      required this.title,
      required this.list,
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
            SizedBox(height: 6,),
            Container(
              height: 36,
              child: MSXSearchBoxWidget(
                hintText: context.l10n().jc_search,
                onEditingComplete: (value) {
                  var list = [];

                  if (widget.list is List<MSXPayFiatModelSelector>) {
                    list = widget.list.filter((element) {
                      return element.fiat
                              ?.toLowerCase()
                              .contains(value.toLowerCase()) ??
                          false;
                    }).toList();
                  }
                  if (widget.list is List<MSXPayCryptosModelSelector>) {
                    list = widget.list.filter((element) {
                      return element.crypto
                              ?.toLowerCase()
                              .contains(value.toLowerCase()) ??
                          false;
                    }).toList();
                  }
                  if (widget.list is List<MSXThirdPartyChannelModelSelector>) {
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
            SizedBox(height: 12,),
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
            getText(model),
            getSelectArrow(model)
          ],
        ),
      ),
    );
  }

  Widget getSelectArrow(dynamic model) {
    var select = false;

    if ((model is MSXPayFiatModelSelector) && (widget.selectModel is MSXPayFiatModelSelector)) {
      select = model.fiat == widget.selectModel.fiat;
    }

    if ((model is MSXPayCryptosModelSelector) && (widget.selectModel is MSXPayCryptosModelSelector)) {
      select = model.crypto == widget.selectModel.crypto;
    }

    if ((model is MSXThirdPartyChannelModelSelector) && (widget.selectModel is MSXThirdPartyChannelModelSelector)) {
      select = model.channel == widget.selectModel.channel;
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
    if (model is MSXPayFiatModelSelector) {
      text = model.fiat ?? "";
    }
    if (model is MSXPayCryptosModelSelector) {
      text = model.crypto ?? "";
    }
    if(model is MSXThirdPartyChannelModelSelector){
      text=model.channel??"";
    }
    return Text(
      text,
      style: context.h2().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.medium),
    );
  }


}
