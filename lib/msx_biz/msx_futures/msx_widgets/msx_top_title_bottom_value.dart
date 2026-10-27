import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/generated/jc_assets.dart';

// 合约持仓列表CELL里面的，上面标题，下面是值
class MSXJCTopTitleBottomValue extends StatefulWidget {
  const MSXJCTopTitleBottomValue({
    super.key,
    required this.title,
    required this.value,
    this.isShowAdd = false,
    this.width = 100,
    this.titleStyle,
    this.valueStyle,
    this.alignment = Alignment.centerLeft,
    this.addBtnCallBack,
    this.titleCallBack,
  });

  // 标题
  final String title;
  // 数值
  final String value;
  // 添加按钮
  final bool isShowAdd;
  // 宽度
  final double? width;
  // 标题样式
  final TextStyle? titleStyle;
  // 数值样式
  final TextStyle? valueStyle;
  // 居中位置
  final Alignment alignment;
  // 添加按钮回调
  final Function()? addBtnCallBack;
  // 标题回调
  final Function()? titleCallBack;

  @override
  State<MSXJCTopTitleBottomValue> createState() => MSX_JCTopTitleBottomValueState();
}

class MSX_JCTopTitleBottomValueState extends State<MSXJCTopTitleBottomValue> {
  @override
  Widget build(BuildContext context) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    TextAlign txAlign = TextAlign.start;
    if (widget.alignment == Alignment.centerLeft) {
      crossAxisAlignment = CrossAxisAlignment.start;
      txAlign = TextAlign.start;
    } else if (widget.alignment == Alignment.center) {
      crossAxisAlignment = CrossAxisAlignment.center;
      txAlign = TextAlign.center;
    } else if (widget.alignment == Alignment.centerRight) {
      crossAxisAlignment = CrossAxisAlignment.end;
      txAlign = TextAlign.end;
    }
    // 标题
    Widget titleWidget = Container(
      alignment: widget.alignment,
      child: Container(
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
        child: AutoSizeText(
          widget.title,
          softWrap: false,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.titleStyle ?? context.cvColors().textSecond.s12W400,
          minFontSize: 8,
        ),
      ),
    );
    return Container(
      width: widget.width,
      alignment: widget.alignment,
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        children: [
          // 第一行标题
          InkWell(
            onTap: () {
              widget.titleCallBack?.call();
            },
            child: titleWidget,
          ),
          // 第二行值
          Container(
            alignment: widget.alignment,
            margin: const EdgeInsets.only(top: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                    fit: FlexFit.loose,
                    child: Text(
                        widget.value,
                      style: widget.valueStyle ?? context.cvColors().textFirst.s14W400,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: txAlign,
                    )),
                if (widget.isShowAdd == true)
                  InkWell(
                    onTap: () {
                      widget.addBtnCallBack?.call();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: 2, top: 1),
                      width: 14,
                      height: 14,
                      alignment: widget.alignment,
                      child: SvgPicture.asset(
                        MsximageAsset.assetSvgMsxSpotAddAvailableIcon,
                        width: 14,
                        height: 14,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textThird,
                            BlendMode.srcATop),
                      ),
                    ),
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
