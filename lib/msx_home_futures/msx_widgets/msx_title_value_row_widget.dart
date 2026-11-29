import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXJCTitleValueRowWidget extends ConsumerStatefulWidget {
  const MSXJCTitleValueRowWidget({
    super.key,
    required this.title,
    this.value = "",
    this.titleStyle,
    this.titleMaxLines,
    this.valueStyle,
    this.marginTop = 0,
    // this.height = 12,
    this.titleClickCallBack,
    this.isCheckLogin = true,
  });

  final String title;
  final String value;
  final double marginTop;
  // final double height;
  final Function()? titleClickCallBack;
  final TextStyle? titleStyle;
  final int? titleMaxLines;
  final TextStyle? valueStyle;
  final bool? isCheckLogin;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCTitleValueRowWidgetState();
  }
}

class MSXJCTitleValueRowWidgetState extends ConsumerState<MSXJCTitleValueRowWidget> {
  @override
  Widget build(BuildContext context) {
    return _oneTitleValueWidget();
  }

  /// 一行标题和Value
  Widget _oneTitleValueWidget() {
    TextStyle titleTextStyle;
    Color borderColor;
    if (widget.titleStyle != null) {
      titleTextStyle = widget.titleStyle!;
      borderColor = titleTextStyle.color!;
    } else {
      titleTextStyle = context.cvColors().textThird.s14W400;
      borderColor = context.cvColors().textThird;
    }

    return Container(
      // height: kJCTitleValueRowHeight,
      alignment: Alignment.centerLeft,
      margin: EdgeInsets.only(top: widget.marginTop),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: InkWell(
            onTap: () {
              widget.titleClickCallBack!();
            },
            child: Container(
              decoration: widget.titleClickCallBack != null
                  ? BoxDecoration(
                      border: RDottedLineBorder(
                        dottedLength: 3,
                        dottedSpace: 2,
                        bottom: BorderSide(
                          color: borderColor,
                        ),
                      ),
                    )
                  : null,
              child: AutoSizeText(
                widget.title,
                style: titleTextStyle,
                minFontSize: 8,
                maxLines: widget.titleMaxLines,
                overflow: widget.titleMaxLines == null
                    ? null
                    : TextOverflow.ellipsis,
              ),
            ),
          ),
          ),
          Text(
            maxLines: 1,
            widget.isCheckLogin == true
                ? (MSXUserInfoManager().isLogin() ? widget.value : "--")
                : widget.value,
            style: widget.valueStyle ?? context.cvColors().textFirst.s14W500,
          ),
        ],
      ),
    );
  }
}
