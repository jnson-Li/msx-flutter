import 'package:flutter/material.dart';
import 'package:msx/msx_quota/msx_dialog/msx_select_spot_item_dialog_widget.dart';

Future showSpotItemSelectedDialog({
  required BuildContext context,
  double? top, //距离顶部距离
  required bool isOptionalPage,
  bool? isAddOptional, //true:添加自选，false：删除自选 ->针对于非自选页面
  String? symbol, //点击的市场名称
}) {
  return showDialog(
    barrierDismissible: true,
    context: context,
    builder: (context) {
      return Stack(
        children: [
          Positioned(
            top: top,
            left: 0,
            right: 0,
            child: Center(
              child: MSXSelectSpotItemDialogWidget(
                onlyOneItem: !isOptionalPage,
                isAddOptional: isAddOptional,
                symbol: symbol,
                onClick: (List<dynamic> value) {
                  Navigator.of(context).pop({"item": value});
                },
              ),
            ),
          )
        ],
      );
    },
    barrierColor: Colors.transparent,
  );
}
