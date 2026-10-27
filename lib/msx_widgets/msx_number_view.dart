import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 上下主次，对应设计稿 Type
enum MSXNumberViewType {
  /// 上轻下重：副标题在上，数值在下
  subtitleFirst,

  /// 上重下轻：数值在上，副标题在下
  valueFirst,
}

/// 副标题相对数值的水平对齐，对应 Position
enum MSXNumberViewAlign {
  left,
  middle,
  right,
}

/// 主数值字号，对应 Size=14 / 16 / 18 / 20 / 24 / 28 / 32 / 38 / 56
enum MSXNumberViewSize {
  s14,
  s16,
  s18,
  s20,
  s24,
  s28,
  s32,
  s38,
  s56,
}

/// 由 Size 推导的字号、字重与间距，供渲染与单测共用
class MSXNumberViewVisual {
  const MSXNumberViewVisual({
    required this.size,
    required this.valueSize,
    required this.suffixSize,
    required this.suffixMedium,
    required this.subtitleSize,
    required this.suffixGap,
    required this.valueLineHeight,
  });

  final MSXNumberViewSize size;
  final double valueSize;
  final double suffixSize;
  final bool suffixMedium;
  final double subtitleSize;
  final double suffixGap;
  final double valueLineHeight;

  /// 副标题与数值上下贴合
  static const subtitleGap = MSXUIConstants.spacing0;
  static const iconGap = MSXUIConstants.spacing4;
  static const iconSize = MSXUIConstants.px_14;
  static const lineHeight = 1.3;
  static const largeValueLineHeight = 1.2;
  static const dashLength = 2.0;
  static const dashSpacing = 2.0;
  static const showAsset = 'assets/images/icon/show.svg';
  static const hideAsset = 'assets/images/icon/hide.svg';

  /// 按字号推导主数字、后缀、副标题和数值-单位间距
  static MSXNumberViewVisual resolve(MSXNumberViewSize size) {
    if (size == MSXNumberViewSize.s14) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s14,
        valueSize: MSXUIConstants.textSize14,
        suffixSize: MSXUIConstants.textSize14,
        suffixMedium: false,
        subtitleSize: MSXUIConstants.textSize12,
        suffixGap: MSXUIConstants.spacing4,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s16) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s16,
        valueSize: MSXUIConstants.textSize16,
        suffixSize: MSXUIConstants.textSize14,
        suffixMedium: false,
        subtitleSize: MSXUIConstants.textSize12,
        suffixGap: MSXUIConstants.spacing4,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s18) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s18,
        valueSize: MSXUIConstants.textSize18,
        suffixSize: MSXUIConstants.textSize14,
        suffixMedium: false,
        subtitleSize: MSXUIConstants.textSize12,
        suffixGap: MSXUIConstants.spacing4,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s20) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s20,
        valueSize: MSXUIConstants.textSize20,
        suffixSize: MSXUIConstants.textSize14,
        suffixMedium: false,
        subtitleSize: MSXUIConstants.textSize12,
        suffixGap: MSXUIConstants.spacing4,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s28) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s28,
        valueSize: MSXUIConstants.textSize28,
        suffixSize: MSXUIConstants.textSize14,
        suffixMedium: true,
        subtitleSize: MSXUIConstants.textSize12,
        suffixGap: MSXUIConstants.spacing4,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s32) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s32,
        valueSize: MSXUIConstants.textSize32,
        suffixSize: MSXUIConstants.textSize20,
        suffixMedium: true,
        subtitleSize: MSXUIConstants.textSize14,
        suffixGap: MSXUIConstants.spacing8,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s38) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s38,
        valueSize: MSXUIConstants.textSize38,
        suffixSize: MSXUIConstants.textSize20,
        suffixMedium: true,
        subtitleSize: MSXUIConstants.textSize14,
        suffixGap: MSXUIConstants.spacing8,
        valueLineHeight: lineHeight,
      );
    }
    if (size == MSXNumberViewSize.s56) {
      return const MSXNumberViewVisual(
        size: MSXNumberViewSize.s56,
        valueSize: MSXUIConstants.textSize56,
        suffixSize: MSXUIConstants.textSize24,
        suffixMedium: true,
        subtitleSize: MSXUIConstants.textSize14,
        suffixGap: MSXUIConstants.spacing8,
        valueLineHeight: largeValueLineHeight,
      );
    }
    // 默认 24：指南默认样式，后缀 Medium 14，间距 4
    return const MSXNumberViewVisual(
      size: MSXNumberViewSize.s24,
      valueSize: MSXUIConstants.textSize24,
      suffixSize: MSXUIConstants.textSize14,
      suffixMedium: true,
      subtitleSize: MSXUIConstants.textSize12,
      suffixGap: MSXUIConstants.spacing4,
      valueLineHeight: lineHeight,
    );
  }

  TextStyle valueStyle(MSXColors colors) {
    final color = colors.textFirst;
    TextStyle style;
    switch (size) {
      case MSXNumberViewSize.s14:
        style = color.s14W600;
        break;
      case MSXNumberViewSize.s16:
        style = color.s16W600;
        break;
      case MSXNumberViewSize.s18:
        style = color.s18W600;
        break;
      case MSXNumberViewSize.s20:
        style = color.s20W600;
        break;
      case MSXNumberViewSize.s28:
        style = color.s28W600;
        break;
      case MSXNumberViewSize.s32:
        style = color.s32W600;
        break;
      case MSXNumberViewSize.s38:
        style = color.s38W600;
        break;
      case MSXNumberViewSize.s56:
        style = color.s56W600;
        break;
      case MSXNumberViewSize.s24:
        style = color.s24W600;
        break;
    }
    return style.copyWith(height: valueLineHeight);
  }

  TextStyle suffixStyle(MSXColors colors) {
    final color = colors.textFirst;
    TextStyle style;
    if (suffixSize == MSXUIConstants.textSize24) {
      style = suffixMedium ? color.s24W500 : color.s24W400;
    } else if (suffixSize == MSXUIConstants.textSize20) {
      style = suffixMedium ? color.s20W500 : color.s20W400;
    } else {
      style = suffixMedium ? color.s14W500 : color.s14W400;
    }
    return style.copyWith(height: lineHeight);
  }

  TextStyle subtitleStyle(MSXColors colors) {
    final color = colors.textSecond;
    final style = subtitleSize == MSXUIConstants.textSize14
        ? color.s14W400
        : color.s12W400;
    return style.copyWith(height: lineHeight);
  }
}

/// 设计系统 NumberView，还原 Figma 数值显示
///
/// 数值、后缀和副标题均由调用方传入，组件不提供占位文案。
/// 显隐图标为独立 14 热区，[showIcon] 为 true 时必须传入 [onIconTap]。
class MSXNumberView extends StatelessWidget {
  const MSXNumberView({
    super.key,
    this.type = MSXNumberViewType.subtitleFirst,
    this.align = MSXNumberViewAlign.left,
    this.size = MSXNumberViewSize.s24,
    this.value,
    this.suffix,
    this.subtitle,
    this.showSubtitle = true,
    this.showSuffix = true,
    this.showIcon = false,
    this.underline = false,
    this.hidden = false,
    this.onIconTap,
  }) : assert(
          !showIcon || onIconTap != null,
          'showIcon 为 true 时必须传入 onIconTap',
        );

  final MSXNumberViewType type;
  final MSXNumberViewAlign align;
  final MSXNumberViewSize size;

  /// 主数值，如 86,139.52；空则不展示
  final String? value;

  /// 币种或单位后缀，如 USDT；空则不展示
  final String? suffix;

  /// 副标题；空则不展示
  final String? subtitle;

  final bool showSubtitle;
  final bool showSuffix;
  final bool showIcon;
  final bool underline;

  /// 末尾状态：true 为 hide 图标，false 为 show 图标
  final bool hidden;
  final VoidCallback? onIconTap;

  static const rootKey = Key('msx_number_view');
  static const valueKey = Key('msx_number_view_value');
  static const suffixKey = Key('msx_number_view_suffix');
  static const subtitleKey = Key('msx_number_view_subtitle');
  static const iconKey = Key('msx_number_view_icon');
  static const underlineKey = Key('msx_number_view_underline');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXNumberViewVisual.resolve(size);
    final subtitleRow = _buildSubtitle(colors, visual);
    final valueRow = _buildValue(colors, visual);

    // 根列 hug 内容：Type 决定上下顺序，Position 只对齐副标题与数值行
    return Column(
      key: rootKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _crossAxis,
      children: type == MSXNumberViewType.valueFirst
          ? [
              if (valueRow != null) valueRow,
              if (subtitleRow != null) subtitleRow
            ]
          : [
              if (subtitleRow != null) subtitleRow,
              if (valueRow != null) valueRow
            ],
    );
  }

  CrossAxisAlignment get _crossAxis {
    switch (align) {
      case MSXNumberViewAlign.middle:
        return CrossAxisAlignment.center;
      case MSXNumberViewAlign.right:
        return CrossAxisAlignment.end;
      case MSXNumberViewAlign.left:
        return CrossAxisAlignment.start;
    }
  }

  Widget? _buildSubtitle(MSXColors colors, MSXNumberViewVisual visual) {
    final text = subtitle?.trim() ?? '';
    final hasText = showSubtitle && text.isNotEmpty;
    if (!hasText && !showIcon) {
      return null;
    }

    final style = visual.subtitleStyle(colors);
    Widget? label;
    if (hasText) {
      final title = Text(
        text,
        key: subtitleKey,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
      if (underline) {
        label = CustomPaint(
          key: underlineKey,
          painter: _MSXNumberViewDashPainter(style.color ?? colors.textSecond),
          child: title,
        );
      } else {
        label = title;
      }
    }

    // 副标题簇：文案 + 可选 14 显隐图标，间距 4；窄宽时文案收成省略号
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Flexible(
            fit: FlexFit.loose,
            child: label,
          ),
        if (label != null && showIcon)
          const SizedBox(width: MSXNumberViewVisual.iconGap),
        if (showIcon)
          GestureDetector(
            key: iconKey,
            behavior: HitTestBehavior.opaque,
            onTap: onIconTap,
            child: SizedBox(
              width: MSXNumberViewVisual.iconSize,
              height: MSXNumberViewVisual.iconSize,
              child: SvgPicture.asset(
                hidden
                    ? MSXNumberViewVisual.hideAsset
                    : MSXNumberViewVisual.showAsset,
                width: MSXNumberViewVisual.iconSize,
                height: MSXNumberViewVisual.iconSize,
                fit: BoxFit.contain,
                theme: SvgTheme(currentColor: colors.textSecond),
              ),
            ),
          ),
      ],
    );
  }

  Widget? _buildValue(MSXColors colors, MSXNumberViewVisual visual) {
    final amount = value?.trim() ?? '';
    final unit = suffix?.trim() ?? '';
    final hasValue = amount.isNotEmpty;
    final hasSuffix = showSuffix && unit.isNotEmpty;
    if (!hasValue && !hasSuffix) {
      return null;
    }

    // 数值行：主数字与后缀基线对齐，32+ 间距 8，其余 4
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (hasValue)
          Flexible(
            fit: FlexFit.loose,
            child: Text(
              amount,
              key: valueKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: visual.valueStyle(colors),
            ),
          ),
        if (hasValue && hasSuffix) SizedBox(width: visual.suffixGap),
        if (hasSuffix)
          Text(
            unit,
            key: suffixKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: visual.suffixStyle(colors),
          ),
      ],
    );
  }
}

/// 贴副标题底部绘制 2px 虚线，对齐设计稿 Line
class _MSXNumberViewDashPainter extends CustomPainter {
  const _MSXNumberViewDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var startX = 0.0;
    final y = size.height - 1;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset(startX + MSXNumberViewVisual.dashLength, y),
        paint,
      );
      startX +=
          MSXNumberViewVisual.dashLength + MSXNumberViewVisual.dashSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant _MSXNumberViewDashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
