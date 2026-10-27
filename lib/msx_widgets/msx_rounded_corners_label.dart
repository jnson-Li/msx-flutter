import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 圆角标签
class MSXJCRoundedCornersLabelView extends ConsumerStatefulWidget {
  const MSXJCRoundedCornersLabelView({
    super.key,
    required this.content,
    required this.backgroundColor,
    required this.textColor,
    this.textStyle,
    this.height,
    this.leftRightPadding,
    this.needBgc = true,
  });

  //标签内容
  final String content;

  //标签背景色
  final Color backgroundColor;

  //标签字体颜色
  final Color textColor;

  //标签字体风格
  final TextStyle? textStyle;

  //标签高度
  final double? height;

  //左右边距
  final double? leftRightPadding;

  final bool needBgc;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCRoundedCornersLabelViewState();
  }
}

class MSX_JCRoundedCornersLabelViewState
    extends ConsumerState<MSXJCRoundedCornersLabelView> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding:widget.needBgc? EdgeInsets.symmetric(horizontal: widget.leftRightPadding ?? 10) : const EdgeInsets.symmetric(horizontal:0),
      height: widget.height ?? 22,
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(
            widget.height == null ? 11 : (widget.height ?? 22) / 2),
      ),
      child: Text(widget.content,
          textAlign: TextAlign.center,
          style: (widget.textStyle ?? context.h4()).copyWith(
            color: widget.textColor,
            height: 1.0,
          )),
    );
  }
}
