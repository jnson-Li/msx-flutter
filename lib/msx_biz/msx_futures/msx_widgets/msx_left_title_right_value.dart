import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXJCLeftTitleRightValue extends StatefulWidget {
  const MSXJCLeftTitleRightValue({
    super.key,
    required this.title,
    this.titleStyle,
    required this.value,
    this.valueStyle,
    this.width = double.infinity,
    this.alignment = Alignment.centerLeft,
    this.titleCallBack,
    this.valueCallBack,
  });

  // 标题
  final String title;
  // 标题样式
  final TextStyle? titleStyle;
  // 数值
  final String value;
  // 数值样式
  final TextStyle? valueStyle;
  // 宽度
  final double? width;
  // 位置
  final Alignment alignment;
  // 标题回调
  final Function()? titleCallBack;
  final Function()? valueCallBack;

  @override
  State<MSXJCLeftTitleRightValue> createState() => MSX_JCLeftTitleRightValueState();
}

class MSX_JCLeftTitleRightValueState extends State<MSXJCLeftTitleRightValue> {
  @override
  Widget build(BuildContext context) {
    // 标题
    Widget titleWidget = Container(
      alignment: widget.alignment,
      decoration: widget.titleCallBack != null
          ? BoxDecoration(
        border: RDottedLineBorder(
          dottedLength: 3,
          dottedSpace: 2,
          bottom: BorderSide(
            color: context.cvColors().textSecond,
          ),
        ),
      )
          : null,
      child: Container(
        child: AutoSizeText(
          widget.title,
          softWrap: false,
          maxLines: 1,
          style: widget.titleCallBack != null?
          TextStyle(
            fontSize: widget.titleStyle?.fontSize ?? 12,
            // height: (widget.titleStyle?.fontSize ?? 12) * 1.1,
            color: widget.titleStyle?.color ?? context.cvColors().textSecond,
          ) : (widget.titleStyle ?? context.cvColors().textSecond.s12W400),
          minFontSize: 8,
        ),
      ),
    );
    // 值
    Widget valueWidget = Container(
      decoration: widget.valueCallBack != null
          ? BoxDecoration(
        border: RDottedLineBorder(
          dottedLength: 3,
          dottedSpace: 2,
          bottom: BorderSide(
            color: context.cvColors().textSecond,
          ),
        ),
      )
          : null,
      child: Text(
        widget.value,
        textAlign: TextAlign.end,
        maxLines: 1,
        style: widget.valueStyle ??
            context.cvColors().textFirst.s14W400,
      ),
    );
    return Container(
      width: widget.width,
      alignment: widget.alignment,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 标题
          InkWell(
            onTap: () {
              widget.titleCallBack?.call();
            },
            child: titleWidget,
          ),
          // 值
          InkWell( onTap: () {
            widget.valueCallBack?.call();
          }, child: valueWidget,),
        ],
      ),
    );
  }
}
