import 'package:msx/msx_common/msx_common_export.dart';

///添加防抖
class MSXEditOneButtonWidget extends StatefulWidget {
  const MSXEditOneButtonWidget({
    super.key,
    required this.onClickCallback,
    this.isEnable = true,
    this.additionalSpace = 45,
    this.btnTxt,
    this.needVertical = false,
    this.btnBgColor,
    this.btnTextColor,
    this.debounceDuration = const Duration(milliseconds: 500), // 防抖时间
  });

  final VoidCallback onClickCallback;
  final bool isEnable;
  final int additionalSpace;
  final bool? needVertical;
  final String? btnTxt;
  final Color? btnBgColor;
  final Color? btnTextColor;
  final Duration debounceDuration;

  @override
  State<MSXEditOneButtonWidget> createState() => MSX_EditOneButtonWidgetState();
}

class MSX_EditOneButtonWidgetState extends State<MSXEditOneButtonWidget> {
  DateTime? _lastClickTime;

  bool get _isButtonAvailable {
    if (!widget.isEnable) return false;

    if (_lastClickTime == null ||
        DateTime.now().difference(_lastClickTime!) > widget.debounceDuration) {
      _lastClickTime = DateTime.now();
      return true;
    }
    return false;
  }

  void _handleClick() {
    if (_isButtonAvailable) {
      widget.onClickCallback();
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _handleClick,
      child: Container(
        padding: EdgeInsets.only(
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom +
                widget.additionalSpace),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.symmetric(
              horizontal: 20, vertical: widget.needVertical == true ? 20 : 0),
          alignment: Alignment.center,
          height: 48,
          decoration: BoxDecoration(
              color: widget.isEnable
                  ? widget.btnBgColor ?? context.cvColors().bgInversePrimary
                  : context.cvColors().bgDisable,
              borderRadius: BorderRadius.circular(100)),
          child: Text(widget.btnTxt ?? context.l10n().jc_sure,
              style: context.h2().copyWith(
                  fontWeight: MSXFontWeightXT.medium,
                  color: widget.isEnable
                      ? widget.btnTextColor ??
                          context.cvColors().textInverseMain
                      : context.cvColors().textDisable)),
        ),
      ),
    );
  }
}
