import 'package:flutter/material.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/generated/jc_assets.dart';

///合约余额组件
class MSXAvailableWidget extends StatelessWidget {
  ///合约余额组件
  const MSXAvailableWidget(
      {Key? key, required this.availableAmount, this.unit = "USDT"})
      : super(key: key);

  final double availableAmount;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(
        "Avbl",
        style: TextStyle(color: context.appColors().textDisable, fontSize: 12),
      ),
      Row(
        children: [
          Text(
            "$availableAmount $unit",
            style:
                TextStyle(color: context.appColors().textFirst, fontSize: 12),
          ),
          Image.asset(
            MsximageAsset.assetPngMsxIconsTradeTransfer,
            height: 12,
          )
        ],
      ),
    ]);
  }
}
