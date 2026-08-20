import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

typedef ThirdPaySelectIndexCallBack = Function(dynamic model);



Future showTradeTypeFlitters(BuildContext context, String title, MSXThirdPayFiltrTradeType select,
    List<MSXThirdPayFiltrTradeType> flitter, ThirdPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      barrierColor: context.cvColors().toastBackground,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXThirdPayFlitterListSearch(
            title: title, selectModel: select,flitter: flitter, callBack: callBack);
      });
}

Future showStatusFlitters(BuildContext context, String title, MSXThirdPayFilterStatus select,
    List<MSXThirdPayFilterStatus> flitter, ThirdPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXThirdPayFlitterListSearch(
            title: title, selectModel: select,flitter: flitter, callBack: callBack);
      });
}



// ignore: must_be_immutable
class MSXThirdPayFlitterListSearch extends StatefulWidget {
  String  title;
  List<dynamic> flitter;
  ThirdPaySelectIndexCallBack callBack;
  dynamic selectModel;

  MSXThirdPayFlitterListSearch(
      {super.key,
      required this.title,
      required this.selectModel,
      required this.flitter,
      required this.callBack,});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayFlitterListSearchState();
  }
}

class MSX_ThirdPayFlitterListSearchState extends State<MSXThirdPayFlitterListSearch> {


  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.4,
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
            Expanded(
                child:  ListView(
                children: getFlitterList(),
              ),
            )
          ],
        ),
      ),
    );
  }

  List<Widget> getFlitterList() {
      List<Widget> list =
      widget.flitter.map((e) => getWidget(e)).toList();
      return list;

  }

  Widget getWidget(dynamic content) {
    return InkWell(
      onTap: () {
        widget.callBack(content);
        context.pop();
      },
      child: SizedBox(
        height: 48.0,
        child: Row(
          children: [
            getText(content),
            getSelectArrow(content)
          ],
        ),
      ),
    );
  }

  Widget getSelectArrow(dynamic model) {
    var select = false;
    if(model is MSXThirdPayFiltrTradeType){
      select=model.name==widget.selectModel.name;
    }else if(model is MSXThirdPayFilterStatus){
      select=model.name==widget.selectModel.name;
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

  Widget getText(dynamic str) {
    String? text='';
    if(str is MSXThirdPayFiltrTradeType){
      text=str.name;
    }else if(str is MSXThirdPayFilterStatus){
      text=str.name;
    }
    return Text(
      text??'',
      style: context.h2().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.medium),
    );
  }

  Widget getContent(dynamic model) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          color: context.cvColors().inputBackground),
      child: Center(
        child: Text(
          model ?? '',
          style: context.h4().copyWith(color: context.cvColors().textFirst),
        ),
      ),
    );
  }

}
