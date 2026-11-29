
// 追单的弹窗
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void showTrackingOrdersDialog({
  required BuildContext context,
  required VoidCallback positiveOnPressed,
  String? contractLabel,
}) {
  // final localDataStore = LocalDataStore();
  // localDataStore.getBool(kTrackingOrdersTipsIsOn).then((value) {
  //   if (value == true) {
  //     positiveOnPressed();
  //   } else {
  //     late bool trackingOrdersTipsIsOn = value ?? false;
  //     showGeneralDialog(
  //         context: context,
  //         barrierDismissible: true,
  //         barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  //         transitionDuration: const Duration(milliseconds: 300),
  //         pageBuilder: (BuildContext buildContext, Animation animation, Animation secondaryAnimation) {
  //           return StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
  //             return Dialog(
  //               shape: const RoundedRectangleBorder(
  //                   borderRadius: BorderRadius.all(
  //                       Radius.circular(8)
  //                   )
  //               ),
  //               backgroundColor: context.cvColors().bgFirst,
  //               child: Padding(
  //                 padding: const EdgeInsets.all(16),
  //                 child: MSXJCAlertBasic(
  //                   title: context.l10n().tracking_orders,
  //                   // content: context.l10n().tracking_orders_tips,
  //                   customContent: Align(
  //                     alignment: Alignment.centerLeft,
  //                     child: Column(
  //                       children: [
  //                         Text(
  //                           context.l10n().tracking_orders_tips,
  //                           style: context.h3().copyWith(
  //                             fontWeight: MSXFontWeightXT.regular,
  //                           ),
  //                         ),
  //                         const SizedBox(height: 16,),
  //                         MSXCheckboxView(
  //                           value: trackingOrdersTipsIsOn,
  //                           title: context.l10n().futures_cancel_prompt, // 不再提醒
  //                           textStyle: context.h4().copyWith(
  //                             color: context.cvColors().textSecond,
  //                           ),
  //                           onChanged: (val){
  //                             setState(() {
  //                               trackingOrdersTipsIsOn = val ?? false;
  //                             });
  //                             // localDataStore.setBool(kTrackingOrdersTipsIsOn, val ?? false);
  //                             MSXMMKVUtil.setBool(kTrackingOrdersTipsIsOn, val ?? false);
  //
  //                           },
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                   negativeText: context.l10n().cancel,
  //                   positiveOnPressed: (){
  //                     positiveOnPressed();
  //                     Navigator.of(context).pop();
  //                   },
  //                   positiveText: context.l10n().jc_sure,
  //                   hasSizeBox: true,
  //                 ),
  //               ),
  //             );
  //           });
  //         }
  //     );
  //   }
  // });

  /// 改造存储
  final value = MSXMMKVUtil.getBool(kTrackingOrdersTipsIsOn);

  if (value == true) {
    positiveOnPressed();
  }else {
    late bool trackingOrdersTipsIsOn = value ?? false;
    showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (BuildContext buildContext, Animation animation, Animation secondaryAnimation) {
          return StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
            return Dialog(
              shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                      Radius.circular(8)
                  )
              ),
              backgroundColor: context.cvColors().bgFirst,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: MSXJCAlertBasic(
                  title: context.l10n().tracking_orders,
                  // content: context.l10n().tracking_orders_tips,
                  customContent: Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      children: [
                        if (contractLabel != null) Text(contractLabel),
                        Text(
                          context.l10n().tracking_orders_tips,
                          style: context.h3().copyWith(
                            fontWeight: MSXFontWeightXT.regular,
                          ),
                        ),
                        const SizedBox(height: 16,),
                        MSXCheckboxView(
                          value: trackingOrdersTipsIsOn,
                          title: context.l10n().futures_cancel_prompt, // 不再提醒
                          textStyle: context.h4().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                          onChanged: (val){
                            setState(() {
                              trackingOrdersTipsIsOn = val ?? false;
                            });
                            // localDataStore.setBool(kTrackingOrdersTipsIsOn, val ?? false);
                            MSXMMKVUtil.setBool(kTrackingOrdersTipsIsOn, val ?? false);

                          },
                        ),
                      ],
                    ),
                  ),
                  negativeText: context.l10n().cancel,
                  positiveOnPressed: (){
                    positiveOnPressed();
                    Navigator.of(context).pop();
                  },
                  positiveText: context.l10n().jc_sure,
                  hasSizeBox: true,
                ),
              ),
            );
          });
        },
    );
  }
}