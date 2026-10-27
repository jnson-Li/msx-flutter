import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Selector 外观：Fill 为填充底，Border 为描边底
enum MSXSelectorStyle { fill, border }

/// Selector 高度档位，对应设计稿 Size=32/40/48
enum MSXSelectorSize {
  s32(MSXUIConstants.px_32),
  s40(MSXUIConstants.px_40),
  s48(MSXUIConstants.px_48);

  const MSXSelectorSize(this.height);

  final double height;
}

/// 由选中、悬停、禁用推导出的视觉状态，供组件渲染与单测共用
class MSXSelectorVisual {
  const MSXSelectorVisual({
    required this.background,
    required this.foreground,
    required this.showCheck,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color? border;
  final bool showCheck;

  /// 按设计规范组合 Style / Status / Check，不在业务侧叠加角标
  static MSXSelectorVisual resolve({
    required MSXColors colors,
    required MSXSelectorStyle style,
    required bool selected,
    required bool hovered,
    required bool enabled,
    required bool showCheck,
  }) {
    final isFill = style == MSXSelectorStyle.fill;
    if (!enabled) {
      return MSXSelectorVisual(
        background: isFill ? colors.bgInput : Colors.transparent,
        foreground: colors.textDisable,
        border: isFill ? null : colors.borderStrong,
        showCheck: false,
      );
    }

    final emphasized = selected || hovered;
    Color? border;
    if (isFill) {
      border = emphasized ? colors.borderInput : null;
    } else {
      border = emphasized ? colors.borderInput : colors.borderDefault;
    }

    return MSXSelectorVisual(
      background: isFill ? colors.bgInput : Colors.transparent,
      foreground: colors.textFirst,
      border: border,
      showCheck: selected && showCheck,
    );
  }
}

/// 设计系统 Selector：用于一组有限的快速筛选选项
///
/// 组件只负责单枚选项的外观与点击热区，互斥/多选由业务容器维护。
/// Default 点击后由外部把 [selected] 更新为 Active；[enabled] 为 false 时不响应点击。
class MSXSelector extends StatefulWidget {
  const MSXSelector({
    super.key,
    required this.label,
    this.selected = false,
    this.enabled = true,
    this.showCheck = true,
    this.style = MSXSelectorStyle.fill,
    this.size = MSXSelectorSize.s48,
    this.width = 120,
    this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;

  /// Active 时是否展示右上角 Check 角标，对应设计属性 Check
  final bool showCheck;
  final MSXSelectorStyle style;
  final MSXSelectorSize size;

  /// 设计稿默认宽度 120；传 null 时按文案自适应
  final double? width;
  final VoidCallback? onTap;

  @override
  State<MSXSelector> createState() => _MSXSelectorState();
}

class _MSXSelectorState extends State<MSXSelector> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXSelectorVisual.resolve(
      colors: colors,
      style: widget.style,
      selected: widget.selected,
      hovered: _hovered,
      enabled: widget.enabled,
      showCheck: widget.showCheck,
    );

    // 选项主体：固定高度、水平 12 内边距，整块容器都是点击热区
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: visual.background,
                borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
                border: visual.border == null
                    ? null
                    : Border.all(
                        color: visual.border!, width: MSXUIConstants.px_1),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.spacing12,
                ),
                child: Center(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: visual.foreground.s14W400,
                  ),
                ),
              ),
            ),
          ),
          if (visual.showCheck)
            const Positioned(
              top: -1,
              right: -1,
              width: 16,
              height: 16,
              child: IgnorePointer(
                child: _MSXSelectorCheckMark(),
              ),
            ),
        ],
      ),
    );

    return MouseRegion(
      onEnter: widget.enabled ? (_) => setState(() => _hovered = true) : null,
      onExit: widget.enabled ? (_) => setState(() => _hovered = false) : null,
      cursor:
          widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onTap : null,
        child: SizedBox(
          width: widget.width,
          height: widget.size.height,
          child: content,
        ),
      ),
    );
  }
}

/// Active + Check=True 时的右上角 16×16 角标，颜色跟随主题以保证深浅色对比
class _MSXSelectorCheckMark extends StatelessWidget {
  const _MSXSelectorCheckMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return CustomPaint(
      size: const Size(16, 16),
      painter: MSXSelectorCheckPainter(
        badgeColor: colors.textFirst,
        checkColor: colors.bgInput,
      ),
    );
  }
}

/// 一比一还原 Figma Selector 角标
///
/// 底板：设计稿 SVG path "M0 0H10C13.31 0 16 2.69 16 6V16H6C2.69 16 0 13.31 0 10V0Z"
/// 四角中右上和左下带 radius≈6 圆弧，其余直角。
/// 勾：stroke path "M4 8 L6.25 10.25 L11.5 5"，线宽 1.5，linecap square。
class MSXSelectorCheckPainter extends CustomPainter {
  const MSXSelectorCheckPainter({
    required this.badgeColor,
    required this.checkColor,
  });

  final Color badgeColor;
  final Color checkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 16;
    final sy = size.height / 16;

    // 底板：右上和左下带 radius6 圆弧的异形四边形
    final badge = Path()
      ..moveTo(0, 0)
      ..lineTo(10 * sx, 0)
      ..cubicTo(13.3137 * sx, 0, 16 * sx, 2.68629 * sy, 16 * sx, 6 * sy)
      ..lineTo(16 * sx, 16 * sy)
      ..lineTo(6 * sx, 16 * sy)
      ..cubicTo(2.68629 * sx, 16 * sy, 0, 13.3137 * sy, 0, 10 * sy)
      ..close();
    canvas.drawPath(badge, Paint()..color = badgeColor);

    // 勾：stroke 1.5，linecap square
    final check = Path()
      ..moveTo(4 * sx, 8 * sy)
      ..lineTo(6.25 * sx, 10.25 * sy)
      ..lineTo(11.5 * sx, 5 * sy);
    canvas.drawPath(
      check,
      Paint()
        ..color = checkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * sx
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(covariant MSXSelectorCheckPainter oldDelegate) {
    return badgeColor != oldDelegate.badgeColor ||
        checkColor != oldDelegate.checkColor;
  }
}
