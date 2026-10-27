import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 盘口步进选择按钮：设计稿为 20 高的描边圆角框，
/// 内容区固定 84 宽，避免步进位数从 1 变成 0.0001 时表头左右抖动。
class MSXDepthPrecisionButton extends StatelessWidget {
  /// 内容区宽度，按设计稿固定
  static const double contentWidth = 84;

  static const double buttonHeight = 20;

  static const double horizontalPadding = 8;

  static const double cornerRadius = 4;

  static const double borderWidth = 1;

  /// 按钮整体宽度：内容区加左右内边距和描边
  static const double buttonWidth =
      contentWidth + (horizontalPadding + borderWidth) * 2;

  /// 当前选中的步进，已按展示格式处理
  final String value;

  final VoidCallback? onTap;

  const MSXDepthPrecisionButton({
    super.key,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(cornerRadius);
    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        height: buttonHeight,
        padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
        decoration: BoxDecoration(
          color: context.cvColors().container,
          borderRadius: radius,
          border: Border.all(
            width: borderWidth,
            color: context.cvColors().borderSubtle,
          ),
        ),
        // 这里不能给 Container 设 alignment，否则按钮会撑满整行，
        // 盖住盘口表头左右两侧的买卖标题。
        child: SizedBox(
          width: contentWidth,
          child: Center(
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: context.cvColors().textFirst.s12W400,
            ),
          ),
        ),
      ),
    );
  }
}
