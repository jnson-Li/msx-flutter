import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
/**
 无背景，左侧文字，右侧图标,可点击
 */
class MSXCommTipText extends StatelessWidget {
  final GestureTapCallback? onTap;
  final String text; // 内容
  final TextStyle? textStyle;// 内容样式
  final Widget? tipImage; //左侧提示图片
  const MSXCommTipText({
    super.key,
    required this.text,
    this.textStyle,
    this.tipImage,
    this.onTap
  });

  @override
  Widget build(BuildContext context) {
    final image = tipImage != null ? tipImage : context.walletTipImg(
      color: context.cvColors().textThird,
    );
    final style = textStyle != null ? textStyle :  context.font14().copyWith(color: context.cvColors().textFirst);
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Text(text,style: style),
          const SizedBox(width: 4),
          image!
        ],
      ),
    );
  }
}
