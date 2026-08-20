import 'package:msx/msx_common/msx_common_export.dart';

class MSXOneButtonWidget extends StatelessWidget {
  const MSXOneButtonWidget(
      {super.key,
      this.btnHeight = 48,
      required this.click,
      this.btnEnable,
      required this.txt,
      this.txtStyle,
      this.btnBgColor,
      this.btnDisableBgColor});

  final double? btnHeight;
  final VoidCallback click;
  final bool? btnEnable;
  final String txt;
  final TextStyle? txtStyle;
  final Color? btnBgColor;
  final Color? btnDisableBgColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: btnEnable == true ? click : null,
      child: Container(
        height: btnHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: btnEnable == true
              ? btnBgColor == null
                  ? context.cvColors().bgInversePrimary
                  : btnBgColor
              : (btnDisableBgColor ?? context.cvColors().divideFirstLine),
          borderRadius: const BorderRadius.all(
            Radius.circular(100),
          ),
        ),
        child: Text(
          txt ?? "",
          style: txtStyle != null
              ? txtStyle
              : context.font15().copyWith(
                    color: context.cvColors().textInverseMain,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
        ),
      ),
    );
  }
}
