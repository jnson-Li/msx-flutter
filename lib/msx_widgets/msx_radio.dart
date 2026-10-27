import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Radio 尺寸档位，对应设计稿 Size=12 / Size=14
///
/// - [s12] 图标 12px，图标与文字间距默认 4
/// - [s16] 图标 16px，图标与文字间距默认 8
enum MSXRadioSize {
  s12(12, 4),
  s16(16, 8);

  const MSXRadioSize(this.iconSize, this.defaultGap);

  final double iconSize;
  final double defaultGap;
}

/// 设计系统 Radio 单选框，100% 还原 Figma 设计稿
///
/// 支持 Active / Inactive × Enabled / Disabled 四种状态组合，
/// 以及 12px / 16px 两种尺寸。图标使用 CustomPaint 绘制，不依赖 SVG 资源。
class MSXRadio extends StatelessWidget {
  const MSXRadio({
    super.key,
    required this.value,
    this.onChanged,
    this.label,
    this.labelStyle,
    this.enabled = true,
    this.size = MSXRadioSize.s16,
    this.gap,
  });

  /// 是否选中
  final bool value;

  /// 值变化回调，为 null 或 [enabled]=false 时不响应点击
  final ValueChanged<bool>? onChanged;

  /// 右侧文字标签
  final String? label;

  /// 自定义文字样式，未指定时根据尺寸使用 s12W400 / s14W400
  final TextStyle? labelStyle;

  /// 是否可交互
  final bool enabled;

  /// 图标尺寸档位
  final MSXRadioSize size;

  /// 图标与文字间距，未指定时使用 [MSXRadioSize.defaultGap]
  final double? gap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = _resolveVisual(colors);
    final iconSize = size.iconSize;
    final effectiveGap = gap ?? size.defaultGap;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled && onChanged != null ? () => onChanged!(!value) : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 单选框图标：CustomPaint 一比一还原 Figma SVG
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CustomPaint(
              size: Size(iconSize, iconSize),
              painter: MSXRadioPainter(
                strokeColor: visual.strokeColor,
                fillColor: visual.fillColor,
                indicatorColor: visual.indicatorColor,
              ),
            ),
          ),
          if (label != null && label!.isNotEmpty) ...[
            SizedBox(width: effectiveGap),
            Text(
              label!,
              style: labelStyle ??
                  (size == MSXRadioSize.s12
                      ? visual.textColor.s12W400
                      : visual.textColor.s14W400),
            ),
          ],
        ],
      ),
    );
  }

  /// 根据 value / enabled 推导出视觉参数
  _RadioVisual _resolveVisual(MSXColors colors) {
    if (enabled) {
      if (value) {
        // Active 正常：外圆环 textFirst，内实心圆 textFirst
        return _RadioVisual(
          strokeColor: colors.textFirst,
          fillColor: null,
          indicatorColor: colors.textFirst,
          textColor: colors.textFirst,
        );
      } else {
        // Inactive 正常：外圆环 borderStrong，无填充，无内圆
        return _RadioVisual(
          strokeColor: colors.borderStrong,
          fillColor: null,
          indicatorColor: null,
          textColor: colors.textFirst,
        );
      }
    } else {
      if (value) {
        // Active 禁用：外圆环 borderDefault，填充 bgInput，内圆 borderDefault
        return _RadioVisual(
          strokeColor: colors.borderDefault,
          fillColor: colors.bgInput,
          indicatorColor: colors.borderDefault,
          textColor: colors.textDisable,
        );
      } else {
        // Inactive 禁用：外圆环 borderDefault，填充 bgInput，无内圆
        return _RadioVisual(
          strokeColor: colors.borderDefault,
          fillColor: colors.bgInput,
          indicatorColor: null,
          textColor: colors.textDisable,
        );
      }
    }
  }
}

/// Radio 图标视觉参数
class _RadioVisual {
  const _RadioVisual({
    required this.strokeColor,
    required this.fillColor,
    required this.indicatorColor,
    required this.textColor,
  });

  /// 外圆环描边色
  final Color strokeColor;

  /// 外圆环填充色（禁用态为 bgInput，正常态为 null 表示透明）
  final Color? fillColor;

  /// 内实心圆颜色（选中态才有，未选中为 null）
  final Color? indicatorColor;

  /// 文字颜色
  final Color textColor;
}

/// 一比一还原 Figma Radio 图标的自定义画笔
///
/// 16px 设计稿参数：
/// - 外圆环：center=(8,8), r=7.33, strokeWidth=1.33
/// - 内实心圆：center=(8,8), r=2.67
/// 12px 设计稿参数：
/// - 外圆环：center=(6,6), r=5.5, strokeWidth=1
/// - 内实心圆：center=(6,6), r=2
///
/// 通过按 size 等比缩放，同一套逻辑适用于任意尺寸。
class MSXRadioPainter extends CustomPainter {
  const MSXRadioPainter({
    required this.strokeColor,
    this.fillColor,
    this.indicatorColor,
  });

  final Color strokeColor;
  final Color? fillColor;
  final Color? indicatorColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);

    // 外圆环：stroke 比例 1.33/16 ≈ 0.0833，半径比例 7.33/16 ≈ 0.458
    final strokeWidth = s * 0.0833;
    final outerRadius = s * 0.458;

    // 禁用态填充背景
    if (fillColor != null) {
      canvas.drawCircle(
        center,
        outerRadius,
        Paint()..color = fillColor!,
      );
    }

    // 外圆环描边
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 内实心圆（选中态）：半径比例 2.67/16 ≈ 0.167
    if (indicatorColor != null) {
      final indicatorRadius = s * 0.167;
      canvas.drawCircle(
        center,
        indicatorRadius,
        Paint()..color = indicatorColor!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MSXRadioPainter oldDelegate) {
    return strokeColor != oldDelegate.strokeColor ||
        fillColor != oldDelegate.fillColor ||
        indicatorColor != oldDelegate.indicatorColor;
  }
}
