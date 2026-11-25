import 'package:msx/msx_common/msx_common_export.dart';

class MSXRowTwoButtonWidget2 extends StatelessWidget {
  const MSXRowTwoButtonWidget2(
      {super.key,
      this.leftTxt,
      this.rightTxt,
      this.leftClick,
      this.rightClick,
      this.rightBtnEnable = true,
      this.rightshowLoading,
      this.leftBtnWeakColor = true,
      this.leftStyle,
      this.RightStyle,
      this.rightBgColor,
      this.btnHeight = 48});

  final String? leftTxt;
  final TextStyle? leftStyle;
  final TextStyle? RightStyle;
  final Color? rightBgColor;
  final String? rightTxt;
  final bool? rightBtnEnable;
  final bool? leftBtnWeakColor;
  final VoidCallback? leftClick;
  final VoidCallback? rightClick;
  final double? btnHeight;
  final bool? rightshowLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: btnHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InkWell(
              onTap: leftClick,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: leftBtnWeakColor == true
                      ? context.cvColors().bgSecond
                      : context.cvColors().main,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(100),
                  ),
                ),
                child: Text(
                  leftTxt ?? context.l10n().cancel,
                  style: leftStyle != null
                      ? leftStyle
                      : context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                          ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: InkWell(
              onTap: rightClick,
              child: Stack(children: [
                Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: rightBtnEnable == true
                        ? rightBgColor ?? context.cvColors().bgInversePrimary
                        : context.cvColors().divideFirstLine,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(100),
                    ),
                  ),
                  child: Text(
                    rightTxt ?? "",
                    style: RightStyle != null
                        ? RightStyle
                        : context.font16().copyWith(
                              color: context.cvColors().textInverseMain,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                  ),
                ),
                if (rightshowLoading ?? false)
                  Center(
                      child: SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.0,
                      color: context.cvColors().main,
                    ),
                  ))
              ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
