import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';

import 'package:msx/msx_common/msx_common_export.dart';
/**
 *图标在左侧， 内容比较长，有背景有圆角
*/
class MSXCommonTipWidget extends StatelessWidget {
  final String tip; // 内容
  final TextStyle? textStyle;// 内容样式
  final Widget? tipImage; //左侧提示图片
  final Color? tipImageColor;// 感叹号图片的颜色 有些
  const MSXCommonTipWidget({
    super.key,
    required this.tip,
    this.tipImage,
    this.textStyle,
    this.tipImageColor
  });

  @override
  Widget build(BuildContext context) {

    final image = tipImage != null ? tipImage : context.walletTipImg(color: tipImageColor,height: 16,width: 16);
    final style = textStyle != null ? textStyle :  context.font12().copyWith(color: context.cvColors().textSecond);
    return Container(
        padding: const EdgeInsetsGeometry.symmetric(horizontal: 12,vertical: 8),
        decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(MSXUIConstants.px_12)),
        child: Row(
          crossAxisAlignment:  CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsetsGeometry.fromLTRB(0, 2, 0, 0),
              child: image
            ),
            Expanded(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(8,0,10,0),
                  child: Text(
                    tip,
                    style:style,
                  )
              ),
            )
          ],
        )
    );
  }
}
