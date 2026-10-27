import 'package:flutter/material.dart';
import 'package:msx/msx_quota/msx_dialog/msx_select_spot_item_dialog_widget.dart';

/// 箭头尖端到单元格顶部的间距。
const double kSpotItemDialogTipGap = 10;

Future showSpotItemSelectedDialog({
  required BuildContext context,
  double? top, // 单元格顶部在弹层内的坐标，弹层位于 SafeArea 内
  required bool isOptionalPage,
  bool? isAddOptional, //true:添加自选，false：删除自选 ->针对于非自选页面
  String? symbol, //点击的市场名称
}) {
  return showDialog(
    barrierDismissible: true,
    context: context,
    builder: (context) {
      // 锚点放在单元格上方 10px，再按气泡实际高度整体上移，
      // 使箭头尖端而不是气泡矩形底边距离单元格 10px。
      return Stack(
        children: [
          Positioned(
            top: (top ?? 0) - kSpotItemDialogTipGap,
            left: 0,
            right: 0,
            child: FractionalTranslation(
              translation: const Offset(0, -1),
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
            ),
          )
        ],
      );
    },
    barrierColor: Colors.transparent,
  );
}
