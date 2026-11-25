

import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 通用图标+文字
class MSXCommonIconLable extends StatefulWidget {
  final double? width;
  final double? height;
  final String? lable;
  final int? unreadNum;
  final Color? bgColor;
  final TextStyle? textStyle;
  final double? textFontSize;
  final double? textPaddingTop;
  final double? borderRadius;
  final BoxBorder? boxBorder;
  MSXCommonIconLable({
    this.lable,
    this.unreadNum,
    this.width,
    this.height = 16,
    this.bgColor,
    this.textStyle,
    this.textFontSize = 10,
    this.textPaddingTop = 0,
    this.borderRadius,
    this.boxBorder,
  });

  @override
  State<MSXCommonIconLable> createState() => MSX_CommonIconLableState();
}

class MSX_CommonIconLableState extends State<MSXCommonIconLable> {
  final GlobalKey _containerKey = GlobalKey();
  String? lastText;

  @override
  void initState() {
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    if (widget.unreadNum != null && widget.unreadNum! <= 0) {
      return const SizedBox();
    }
    String mText = widget.unreadNum?.toString() ?? widget.lable ?? '';
    double padding = 0;
    double? textWidth ;
    if (widget.unreadNum != null && widget.unreadNum! > 0) {
      if (widget.unreadNum! > 99) {
        mText = '99+';
        padding = 4;
      } else if (widget.unreadNum! >= 10 && widget.unreadNum! <= 99) {
        padding = 4;
      } else {
        textWidth = widget.height;
      }
    }


    return Container(
      key: _containerKey,
      width: textWidth,
      padding: EdgeInsets.symmetric(horizontal: padding),
      height: widget.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: widget.bgColor ?? context.cvColors().textError,
        border: widget.boxBorder,
        borderRadius: BorderRadius.circular(widget.borderRadius?? 10),
      ),
      child: Container(
        padding: EdgeInsets.only(top: widget.textPaddingTop!),
        child: Text(
          mText,
          textAlign: TextAlign.center,
          style: widget.textStyle?.copyWith(
            height: 1,
          ) ?? context.cvColors().white.s10W600.copyWith(
            height: 1,
          ),
        ),
      ),
    );
  }



}
