import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXJCTopValueBottomTitle extends StatefulWidget {
  const MSXJCTopValueBottomTitle({
    super.key,
    required this.title,
    this.titleStyle,
    this.titleMaxLines = 1,
    this.titleValueSpace = 2,
    required this.value,
    this.valueStyle,
    this.width,
    this.topHeight,
    this.alignment = Alignment.centerLeft,
    this.titleCallBack,
    this.useSysUnderline,
  });

  // 标题
  final String title;
  // 标题样式
  final TextStyle? titleStyle;
  //
  final int titleMaxLines;
  final double titleValueSpace;
  // 数值
  final String value;
  // 数值样式
  final TextStyle? valueStyle;
  // 宽度
  final double? width;
  // value高度
  final double? topHeight;
  // 居中位置
  final Alignment alignment;
  // 标题回调
  final Function()? titleCallBack;
  // 是否使用系统下滑线
  final bool? useSysUnderline;

  @override
  State<MSXJCTopValueBottomTitle> createState() => MSX_JCTopValueBottomTitleState();
}

class MSX_JCTopValueBottomTitleState extends State<MSXJCTopValueBottomTitle> {
  @override
  Widget build(BuildContext context) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (widget.alignment == Alignment.centerLeft) {
      crossAxisAlignment = CrossAxisAlignment.start;
    } else if (widget.alignment == Alignment.center) {
      crossAxisAlignment = CrossAxisAlignment.center;
    } else if (widget.alignment == Alignment.centerRight) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    if (widget.useSysUnderline == true) {
      return Container(
        width: widget.width ?? double.infinity,
        alignment: widget.alignment,
        child: Column(
          crossAxisAlignment: crossAxisAlignment,
          spacing: widget.titleValueSpace,
          children: [
            // 第一行值
            Container(
              alignment: widget.alignment,
              height: widget.topHeight,
              child: AutoSizeText(
                widget.value,
                maxLines: 1,
                minFontSize: 8,
                maxFontSize: widget.valueStyle?.fontSize ?? 14,
                textAlign: TextAlign.center,
                style: widget.valueStyle ?? context.cvColors().textFirst.s14W400,
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                alignment: widget.alignment,
                child: AutoSizeText(
                  widget.title,
                  softWrap: true,
                  maxLines: 2,
                  style: (widget.titleStyle?.color ?? context.cvColors().textSecond)
                      .s12W400
                      .copyWith(
                        decoration: TextDecoration.underline, // 开启下划线
                        decorationStyle: TextDecorationStyle.dashed, // 设置为虚线
                      ),
                  // .copyWith(
                  //   height: 16 / 12, // 设置行高为16 (逻辑像素)
                  //   color: Colors.transparent, // 必须设为透明，否则会和底部的 Paint 颜色重叠
                  //   shadows: [
                  //     Shadow(
                  //         offset: Offset(0, -1), // 将文字稍微向上移，留出下划线空间
                  //         color: widget.titleStyle?.color ?? context.cvColors().textSecond)
                  //   ],
                  //   decoration: TextDecoration.underline,
                  //   decorationColor:
                  //       widget.titleStyle?.color ?? context.cvColors().textSecond,
                  //   decorationStyle: TextDecorationStyle.dashed,
                  // ),
                  overflow: TextOverflow.visible, //
                  minFontSize: 8,
                ),
              )
            ]).onTap(() {
              widget.titleCallBack?.call();
            }),
          ],
        ),
      );
    }

    return Container(
      width: widget.width ?? double.infinity,
      alignment: widget.alignment,
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        spacing: widget.titleValueSpace,
        children: [
          // 第一行值
          Container(
            alignment: widget.alignment,
            height: widget.topHeight,
            child: AutoSizeText(
              widget.value,
              maxLines: 1,
              minFontSize: 8,
              maxFontSize: widget.valueStyle?.fontSize ?? 14,
              textAlign: TextAlign.center,
              style: widget.valueStyle ?? context.cvColors().textFirst.s14W400,
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                alignment: widget.alignment,
                child: Container(
                  decoration: widget.titleCallBack != null
                      ? BoxDecoration(
                          border: RDottedLineBorder(
                            dottedLength: 3,
                            dottedSpace: 2,
                            bottom: BorderSide(
                              color: context.cvColors().textThird,
                            ),
                          ),
                        )
                      : null,
                  child: AutoSizeText(
                    widget.title,
                    softWrap: true,
                    maxLines: 2,
                    style: (widget.titleStyle?.color ?? context.cvColors().textSecond)
                        .s12W400
                        .copyWith(height: 16 / 12),
                    overflow: TextOverflow.visible, //
                    minFontSize: 8,
                  ),
                ))
          ]).onTap(() {
            widget.titleCallBack?.call();
          }),
        ],
      ),
    );
  }
}
