import 'package:msx/msx_common/msx_common_export.dart';

class MSXRowTwoButtonWidget extends StatelessWidget {
  const MSXRowTwoButtonWidget(
      {super.key,
      this.leftTxt,
      this.rightTxt,
      this.leftClick,
      this.rightClick,
      this.rightBtnEnable = true,
      this.leftBtnWeakColor,
      this.leftStyle,
      this.RightStyle,
      this.btnHeight = 48});

  final String? leftTxt;
  final TextStyle? leftStyle;
  final TextStyle? RightStyle;
  final String? rightTxt;
  final bool? rightBtnEnable;
  final bool? leftBtnWeakColor;
  final VoidCallback? leftClick;
  final VoidCallback? rightClick;
  final double? btnHeight;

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
                  leftTxt ?? "",
                  style: leftStyle != null
                      ? leftStyle
                      : context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textWhite,
                          ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: InkWell(
              onTap: rightClick,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rightBtnEnable == true
                      ? context.cvColors().main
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
                            fontWeight: MSXFontWeightXT.medium,
                            color: context.cvColors().textWhite,
                          ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
