import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';

typedef CancelCardCalBack = Function(dynamic model);

Future showJuCardDescribe(
    BuildContext context, MSXCardDes? juCardDes, CancelCardCalBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXCarrdDescribe(
            title: context.l10n().jucard_card_info,
            mJuCardDes: juCardDes,
            callBack: callBack);
      });
}

class MSXCarrdDescribe extends StatefulWidget {
  MSXCardDes? mJuCardDes;
  CancelCardCalBack callBack;
  String title;
  MSXCarrdDescribe(
      {super.key,
      required this.title,
      required this.mJuCardDes,
      required this.callBack});

  @override
  State<StatefulWidget> createState() {
    return MSX_JuCarrdDescribeState();
  }
}

class MSX_JuCarrdDescribeState extends State<MSXCarrdDescribe> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.only(
            left: 16.0, right: 16.0,bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 20,
            ),
            Text(
              widget.title,
              style: context.cvColors().textFirst.s18W600,
            ),
            SizedBox(
              height: 20,
            ),
            _cardDesItem(
              context.l10n().jucard_card,
              widget.mJuCardDes?.cardNumber ?? '',
            ),
            SizedBox(
              height: 16,
            ),
            _cardDesItem(
                context.l10n().jucard_cvv, widget.mJuCardDes?.cvv ?? ''),
            SizedBox(
              height: 16,
            ),
            _cardDesItem(context.l10n().jucard_card_deadline,
                widget.mJuCardDes?.expiryDate ?? ''),
            SizedBox(
              height: 32,
            ),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(1000)),
                      child: Center(
                        child: Text(
                          context.l10n().close,
                          style: context.cvColors().textFirst.s16W500,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 10,
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(
                          text: widget.mJuCardDes?.cardNumber ?? ''));
                      XCMToast.success(context.l10n().copy_success);
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                          color: context.cvColors().main,
                          borderRadius: BorderRadius.circular(1000)),
                      child: Center(
                        child: AutoSizeText(
                          minFontSize: 8,
                          maxLines: 1,
                          context.l10n().copy_card_num,
                          style: context.cvColors().white.s16W500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _cardDesItem(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: context.cvColors().textSecond.s14W400,
            ),
          ),
          Text(
            value,
            style: context.cvColors().textFirst.s14W500,
          )
        ],
      ),
    );
  }
}
