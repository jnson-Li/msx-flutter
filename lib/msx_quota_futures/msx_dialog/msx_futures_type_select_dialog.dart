import 'package:flutter/material.dart';

import 'package:msx/msx_quota_futures/msx_dialog/msx_futures_type_select_widget.dart';

Future showFuturesTypeItemSelectedDialog({
  required BuildContext context,
  double? top, //距离顶部距离
  int defaultItem = 0, //已选中的条目
}) {
  return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      builder: (context) {
        return Stack(
          children: [
            Positioned(
              top: top,
              right: 10,
              child: Center(
                child: MSXFuturesTypeSelectWidget(
                  onChanged: (value) {
                    Navigator.of(context).pop({"item": value});
                  },
                  selectIndex: defaultItem,
                ),
              ),
            )
          ],
        );
      });
}
