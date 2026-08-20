import 'package:flutter/material.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class MSXLeverageButton extends StatelessWidget {
  const MSXLeverageButton(
      {super.key,
      required this.leverageType,
      required this.leverage,
      required this.leverageColor});

  final MSXLeverageType leverageType; // 杠杆类型 全仓和空仓
  final int leverage; //杠杆倍数
  final Color leverageColor; //杠杆字体颜色

  @override
  Widget build(BuildContext context) {
    String levelTitle =
        leverageType == MSXLeverageType.ISOLATED ? "isolated" : "cross";
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
          color: MSXAppTheme.of(context).colors.inputBackground, //设置背景颜色
          borderRadius: const BorderRadius.all(Radius.circular(3))),
      child: Center(
        child: Row(
          children: [
            Text(levelTitle,
                style: TextStyle(
                    color: MSXAppTheme.of(context).colors.textFirst,
                    fontSize: 12)),
            Text(
              "${leverage}X",
              style: TextStyle(color: leverageColor, fontSize: 12),
            ),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: MSXAppTheme.of(context).colors.blackWhiteA40,
            )
          ],
        ),
      ),
    );
  }
}
