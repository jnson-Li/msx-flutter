import 'package:msx/msx_theme/msx_Colors.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
/**
 * new 标签
 * 最小宽度26
 * */
class MSXCommonTag extends StatelessWidget {
  final Color? bgColor; // 背景色
  final String text;
  final double? radius;
  final TextStyle? style; //字体风格
  final double? height;
  final double? minWidth;
  final EdgeInsetsGeometry? padding;
  const MSXCommonTag({super.key,
    this.bgColor,
    required this.text,
    this.radius = 10,
    this.height = 16,
    this.minWidth = 26,
    this.padding = const EdgeInsets.symmetric(
      horizontal: 4, vertical: 0,
    ),
    this.style
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = style ?? MSXJCBaseColor.orange6.s12W500;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth!),//限制最小宽度26
      child: Container(
        height: height!,
        padding: padding!,
        decoration: BoxDecoration(
          color: bgColor ?? context.cvColors().bgQuaternary,
          borderRadius: BorderRadius.all(
            Radius.circular(radius!),
          ),
        ),
        child: Center(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: textStyle,
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
              applyHeightToLastDescent: false,
            ),
          ),
        ),
      ),
    );
  }
}
