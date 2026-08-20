import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';


class MSXWalletConnectAlert {
  /// Show error alert dialog
  static Future<void> show(
    BuildContext? context, {
    required String message,
  }) async {
    if (context == null) return;

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        Size size = MediaQuery.of(context).size;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          backgroundColor: context.cvColors().bgFirst,
          alignment: Alignment.topCenter,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            height: 250,
            width: 350,
            padding: EdgeInsets.symmetric(vertical: size.height * 0.015),
            decoration:  BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: BorderRadius.all(Radius.circular(12)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x3F000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                  spreadRadius: 0,
                )
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(context.l10n().wallet_connect_error_title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: context.font20().medium()),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Text(message,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      style: context.font17().regular()),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: MSXRowTwoButtonWidget2(
                    rightBtnEnable: true,
                    leftClick: () {
                      Navigator.of(dialogContext).pop();
                      // context.pop();
                    },
                    rightTxt: context.l10n().confirm,
                    rightClick: () {
                      Navigator.of(dialogContext).pop();
                      // context.pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
