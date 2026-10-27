
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_flitter_list_dialog.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

Future showMethodsList(BuildContext context, MSXPayMethodsModel selectModel,
    List<MSXPayMethodsModel> list, ThirdPaySelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXThirdPayMethodsListWidget(
            selectMethod: selectModel, list: list, callBack: callBack);
      });
}

// ignore: must_be_immutable
class MSXThirdPayMethodsListWidget extends StatefulWidget {
  MSXPayMethodsModel selectMethod;
  List<MSXPayMethodsModel> list;
  ThirdPaySelectIndexCallBack callBack;

  MSXThirdPayMethodsListWidget(
      {super.key,
      required this.selectMethod,
      required this.list,
      required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayMethodsList();
  }
}

class MSX_ThirdPayMethodsList extends State<MSXThirdPayMethodsListWidget> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.5,
      child: SafeArea(
          top: false,
          right: false,
          left: false,
          bottom: true,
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
                  child: Text(context.l10n().otc_choose_pay_way,style:context.font16().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500
                  ) ,),
                ),
              ),
              Expanded(
                  child: ListView(
                    children: getContent(),
                  ),),
              Container(
                height: 8,
                color: context.cvColors().inputBackground,
              ),
              // InkWell(
              //   onTap: () {
              //     context.pop();
              //   },
              //   child: SizedBox(
              //     height: 44,
              //     child: Center(
              //       child: Text(
              //         context.l10n().cancel,
              //         style: context
              //             .h2()
              //             .copyWith(fontWeight: MSXFontWeightXT.regular),
              //       ),
              //     ),
              //   ),
              // )
            ],
          )),
    );
  }

  List<Widget> getContent() {
    return widget.list.map((e) => getItem(e)).toList();
  }

  Widget getItem(MSXPayMethodsModel item) {
    return InkWell(
      onTap: () {
        widget.callBack(item);
        context.pop();
      },
      child: Column(
        children: [
          Container(
            height: 50,
            padding:
                const EdgeInsets.only(left: 15, right: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                width: 1,
                color: context.cvColors().divideSecondLine
              )

            ),
            child: Row(
              children: [
                SizedBox(
                  width: 31,
                  height: 31,
                  child: MSXJCNetWorkImage(
                    item.iconUrl ?? "",
                    fit: BoxFit.contain,
                    placeholderWidget: Container(
                      color: context.cvColors().inputBackground,
                    ),
                  ),
                ),
                const SizedBox(width: 10,),
                Expanded(
                    child: Text(
                  item.method ?? "",
                  style: context
                      .h3()
                      .copyWith(fontWeight: MSXFontWeightXT.regular, fontSize: 16),
                  textAlign: TextAlign.left,
                )),
                item.id == widget.selectMethod.id
                    ? SvgPicture.asset(
                        MsximageAsset.assetSvgMsxThirdFiatSearchBoxSelect)
                    : const SizedBox()
              ],
            ),
          ),
          const SizedBox(height: 12,)
        ],
      ).intoPadding(padding: const EdgeInsets.only(left: 20.0,right: 20.0)),
    );
  }

}
