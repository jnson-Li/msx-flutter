import 'package:msx/msx_common/msx_common_export.dart';

///添加防抖
class MSXBottomRowTwoButton extends StatefulWidget {
  const MSXBottomRowTwoButton({
    super.key,
    this.isEnable = true,
    this.additionalSpace = 35,
    this.btnTxt,
    this.needVertical = false,
    this.btnBgColor,
    this.btnTextColor,
    this.leftClick,
    this.rightClick,
    this.rightBtnEnable = true,
    this.leftBtnWeakColor = true,
    this.leftTxt,
    this.rightTxt,
    this.leftStyle,
    this.RightStyle,
    this.rightBgColor,
    this.btnHeight = 52,
  this.leftBoxDecoration,
    this.debounceDuration = const Duration(milliseconds: 500), // 防抖时间
  });

  final bool isEnable;
  final int additionalSpace;
  final bool? needVertical;
  final String? btnTxt;
  final Color? btnBgColor;
  final Color? btnTextColor;
  final Duration debounceDuration;
  final String? leftTxt;
  final TextStyle? leftStyle;
  final TextStyle? RightStyle;
  final Color? rightBgColor;
  final String? rightTxt;
  final bool? rightBtnEnable;
  final bool? leftBtnWeakColor;
  final VoidCallback? leftClick;
  final double btnHeight;
  final VoidCallback? rightClick;
  final BoxDecoration? leftBoxDecoration;

  @override
  State<MSXBottomRowTwoButton> createState() => MSX_BottomRowTwoButtonState();
}

class MSX_BottomRowTwoButtonState extends State<MSXBottomRowTwoButton> {

  DateTime? _lastLeftClickTime;
  DateTime? _lastRightClickTime;

  bool _isButtonAvailable(DateTime? lastClickTime) {
    if (!widget.isEnable) return false;

    final now = DateTime.now();
    if (lastClickTime == null ||
        now.difference(lastClickTime) > widget.debounceDuration) {
      return true;
    }
    return false;
  }

  void _handleClickLeft() {
    if (_isButtonAvailable(_lastLeftClickTime)) {
      _lastLeftClickTime = DateTime.now();
      widget.leftClick?.call();
    }
  }

  void _handleClickRight() {
    if (_isButtonAvailable(_lastRightClickTime)) {
      _lastRightClickTime = DateTime.now();
      widget.rightClick?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      child: Container(
          height: widget.btnHeight + widget.additionalSpace,
          padding: EdgeInsets.only(
              top: 12,
              left: 20,
              right: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom +
                  widget.additionalSpace),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap:_handleClickLeft,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: widget.leftBoxDecoration ?? BoxDecoration(
                        color: widget.leftBtnWeakColor == true
                            ? context.cvColors().bgSecond
                            : context.cvColors().main,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(100),
                        ),
                        border: Border.all()
                    ),
                    child: Text(
                      widget.leftTxt ?? context.l10n().cancel,
                      style: widget.leftStyle != null
                          ? widget.leftStyle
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
                  onTap: _handleClickRight,
                  child: Stack(children: [
                    Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: widget.rightBtnEnable == true
                            ? widget.rightBgColor ??
                                context.cvColors().bgInversePrimary
                            : context.cvColors().divideFirstLine,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(100),
                        ),
                      ),
                      child: Text(
                        widget.rightTxt ?? "",
                        style: widget.RightStyle != null
                            ? widget.RightStyle
                            : context.font16().copyWith(
                                  color: context.cvColors().textInverseMain,
                                  fontWeight: MSXFontWeightXT.medium,
                                ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          )),
    );
  }
}
