import 'package:flutter/material.dart';

import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_select_color_dialog_widget.dart';

///展示颜色选择弹窗
void showColorSelectDialog(
    {required BuildContext context,
    double? top, //距离顶部距离
    required int selectColor,//当前选中的色值
    ValueChanged<int?>? onChanged}) {
  showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) {
        return Stack(
          children: [
            Positioned(
              width: 230,
              top: top,
              right: 16,
              child: Material(
                type: MaterialType.transparency,
                child: MSXSelectColorDialogWidget(
                  selectColor: selectColor,
                  listData: MSXDefaultKlineData.getDefaultMaEmaData(),
                  onChanged: (value) {
                    onChanged?.call(value);
                  },
                ),
              ),
            )
          ],
        );
      });
}
