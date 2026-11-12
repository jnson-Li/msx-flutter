import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_debounce_button.dart';
import 'package:getwidget/getwidget.dart';

/// 带有 4 大小的圆角 button
class MSXSquareJCButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String text;
  final Color? backgroundColor;
  final Color? textColor;
  final double? fontSize;
  final double? height;

  const MSXSquareJCButton(
    this.text, {
    required this.onPressed,
    Key? key,
    this.backgroundColor,
    this.textColor,
    this.fontSize,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GFButton(
      onPressed: onPressed,
      fullWidthButton: true,
      color: backgroundColor ?? context.cvColors().main,
      size: height ?? GFSize.LARGE,
      // ignore: sort_child_properties_last
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: AutoSizeText(maxLines: 1, text),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 0),
      disabledColor: context.cvColors().mainA20,
      textStyle: TextStyle(
          fontSize: fontSize ?? 14,
          height: 1.1,
          fontFamily: "Switzer",
          fontWeight: FontWeight.w500,
          color: onPressed == null
              ? context.cvColors().textBlackA40
              : textColor ?? context.cvColors().textBlack),
      shape: GFButtonShape.pills,
      borderShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(height != null ? height! / 2 : GFSize.LARGE / 2),
      ),
    );
  }
}

// rounded button
class MSXRoundedButton extends StatelessWidget {
  const MSXRoundedButton(
    this.text, {
    super.key,
    this.onPressed,
    this.backgroundColor,
    this.borderColor,
    this.textColor,
    this.fontSize,
    this.borderRadius = 8,
    this.boxShadow,
    this.height,
  });

  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? textColor;
  final double? fontSize;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final borderColor = this.borderColor;
    return MSXDebounceButton(
      onPressed: onPressed,
      child: Container(
        height: height ?? 48,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: backgroundColor ?? context.cvColors().main,
          borderRadius: BorderRadius.circular(borderRadius),
          border: borderColor != null
              ? Border.fromBorderSide(BorderSide(color: borderColor))
              : null,
          boxShadow: boxShadow,
        ),
        child: AutoSizeText(
          text,
          minFontSize: 8,
          maxLines: 1,
          style: TextStyle(
              fontSize: fontSize ?? 16,
              fontFamily: 'Switzer',
              fontWeight: MSXFontWeightXT.medium,
              color: textColor ?? context.cvColors().textIconStaticButtonText),
        ),
      ),
    );
  }
}

/// 通用按钮样式 (New)
/// 设计系统通用按钮 Style，对应 Figma Button 通用按钮
enum MSXGeneralButtonStyle {
  primary,
  brand,
  secondary,
  green,
  red,
}

/// 设计系统通用按钮高度，对应 Figma Size
enum MSXGeneralButtonSize {
  s56(56, 32, 16, 20, 8),
  s48(48, 24, 16, 20, 8),
  s40(40, 20, 14, 16, 6),
  s36(36, 16, 14, 16, 6),
  s32(32, 12, 12, 12, 4),
  s24(24, 8, 12, 12, 4);

  const MSXGeneralButtonSize(
    this.height,
    this.horizontalPadding,
    this.fontSize,
    this.iconSize,
    this.iconGap,
  );

  final double height;
  final double horizontalPadding;
  final double fontSize;
  final double iconSize;
  final double iconGap;
}

/// 由 Style / enabled / pressed 推导出的颜色，供渲染与单测共用
class MSXGeneralButtonVisual {
  const MSXGeneralButtonVisual({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;

  static MSXGeneralButtonVisual resolve({
    required MSXColors colors,
    required MSXGeneralButtonStyle style,
    required bool enabled,
    required bool pressed,
  }) {
    if (!enabled) {
      return MSXGeneralButtonVisual(
        background: colors.btnSoft,
        foreground: colors.textDisable,
      );
    }

    switch (style) {
      case MSXGeneralButtonStyle.primary:
        return MSXGeneralButtonVisual(
          background: pressed ? colors.btnPrimaryActive : colors.btnPrimary,
          foreground: colors.textInverseMain,
        );
      case MSXGeneralButtonStyle.brand:
        return MSXGeneralButtonVisual(
          background: pressed ? colors.primaryClick : colors.primary,
          foreground: colors.colorBlack,
        );
      case MSXGeneralButtonStyle.secondary:
        return MSXGeneralButtonVisual(
          background: pressed ? colors.btnSoftActive : colors.btnSoft,
          foreground: colors.textFirst,
        );
      case MSXGeneralButtonStyle.green:
        return MSXGeneralButtonVisual(
          background: pressed ? colors.greenClick : colors.success,
          foreground: colors.colorWhite,
        );
      case MSXGeneralButtonStyle.red:
        return MSXGeneralButtonVisual(
          background: pressed ? colors.redClick : colors.error,
          foreground: colors.colorWhite,
        );
    }
  }
}

/// 设计系统通用按钮，还原 Figma Button 通用按钮
///
/// 默认 Style=Primary、Size=48、Max Radius=True。Loading 时隐藏文案和图标，
/// 只展示旋转指示器，并阻止重复点击。
class MSXGeneralButton extends StatefulWidget {
  const MSXGeneralButton({
    super.key,
    this.label,
    this.style = MSXGeneralButtonStyle.primary,
    this.size = MSXGeneralButtonSize.s48,
    this.enabled = true,
    this.loading = false,
    this.maxRadius = true,
    this.expanded = false,
    this.labelFontSize,
    this.onlyIcon = false,
    this.icon,
    this.prefixIcon,
    this.suffixIcon,
    this.onTap,
  });

  final String? label;
  final MSXGeneralButtonStyle style;
  final MSXGeneralButtonSize size;
  final bool enabled;
  final bool loading;
  final bool maxRadius;
  final bool expanded;
  final double? labelFontSize;
  final bool onlyIcon;

  /// 纯 Icon 按钮使用的图标，业务自行传入任意 Widget / SVG
  final Widget? icon;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final VoidCallback? onTap;

  static const tapKey = Key('msx_general_button');

  @override
  State<MSXGeneralButton> createState() => _MSXGeneralButtonState();
}

class _MSXGeneralButtonState extends State<MSXGeneralButton>
    with SingleTickerProviderStateMixin {
  static const _loadingAsset = 'assets/images/icon/loading.svg';

  bool _pressed = false;
  late final AnimationController _loadingController;

  bool get _canTap => widget.enabled && !widget.loading;

  @override
  void initState() {
    super.initState();
    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _syncLoadingAnimation();
  }

  @override
  void didUpdateWidget(covariant MSXGeneralButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading != widget.loading) {
      _syncLoadingAnimation();
    }
  }

  @override
  void dispose() {
    _loadingController.dispose();
    super.dispose();
  }

  void _syncLoadingAnimation() {
    if (widget.loading) {
      _loadingController.repeat();
    } else {
      _loadingController.stop();
      _loadingController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visual = MSXGeneralButtonVisual.resolve(
      colors: context.cvColors(),
      style: widget.style,
      enabled: widget.enabled,
      pressed: _pressed && _canTap,
    );
    final radius = widget.maxRadius ? widget.size.height : MSXUIConstants.px_8;

    return GestureDetector(
      key: MSXGeneralButton.tapKey,
      behavior: HitTestBehavior.opaque,
      onTapDown: _canTap ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _canTap ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: _canTap ? () => setState(() => _pressed = false) : null,
      onTap: _canTap ? widget.onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: widget.size.height,
        width: widget.onlyIcon
            ? widget.size.height
            : (widget.expanded ? double.infinity : null),
        padding: widget.onlyIcon
            ? EdgeInsets.zero
            : EdgeInsets.symmetric(horizontal: widget.size.horizontalPadding),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: widget.loading
            ? _loadingIcon(visual.foreground)
            : _content(visual.foreground),
      ),
    );
  }

  /// 文案单行截断；前后图标与文字间距随 Size 变化
  Widget _content(Color foreground) {
    if (widget.onlyIcon) {
      return _tintIcon(
        widget.icon ?? widget.prefixIcon ?? widget.suffixIcon,
        foreground,
      );
    }

    final label = widget.label ?? '';
    final style = foreground.s16W500.copyWith(
      fontSize: widget.labelFontSize ?? widget.size.fontSize,
      height: 1.3,
    );
    return Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.prefixIcon != null) ...[
          _tintIcon(widget.prefixIcon, foreground),
          SizedBox(width: widget.size.iconGap),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
        if (widget.suffixIcon != null) ...[
          SizedBox(width: widget.size.iconGap),
          _tintIcon(widget.suffixIcon, foreground),
        ],
      ],
    );
  }

  Widget _loadingIcon(Color color) {
    return RotationTransition(
      turns: _loadingController,
      child: SvgPicture.asset(
        _loadingAsset,
        width: widget.size.iconSize,
        height: widget.size.iconSize,
        theme: SvgTheme(currentColor: color),
      ),
    );
  }

  Widget _tintIcon(Widget? icon, Color color) {
    if (icon == null) {
      return SizedBox(
        width: widget.size.iconSize,
        height: widget.size.iconSize,
      );
    }
    return IconTheme(
      data: IconThemeData(color: color, size: widget.size.iconSize),
      child: SizedBox(
        width: widget.size.iconSize,
        height: widget.size.iconSize,
        child: icon,
      ),
    );
  }
}

/// 按钮内图标：传入任意 SVG 资源路径，颜色和尺寸跟随当前按钮
class MSXGeneralButtonIcon extends StatelessWidget {
  const MSXGeneralButtonIcon(
    this.assetPath, {
    super.key,
    this.size,
    this.color,
  });

  static const copy = 'assets/images/icon/copy.svg';
  static const add = 'assets/images/icon/add.svg';
  static const close = 'assets/images/icon/close.svg';
  static const search = 'assets/images/icon/search.svg';
  static const share = 'assets/images/icon/share_network.svg';
  static const arrowRight = 'assets/images/icon/arrow_right.svg';
  static const info = 'assets/images/icon/circle_filled_info.svg';

  final String assetPath;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final resolvedSize = size ?? iconTheme.size ?? MSXUIConstants.px_20;
    return SvgPicture.asset(
      assetPath,
      width: resolvedSize,
      height: resolvedSize,
      theme: SvgTheme(
        currentColor: color ?? iconTheme.color ?? Colors.white,
      ),
    );
  }
}

/// 文字按钮 Style，对应 Figma ButtonText
enum MSXGeneralTextButtonStyle {
  black,
  gray,
  brand,
}

/// 文字按钮字号
enum MSXGeneralTextButtonSize {
  s14(14),
  s12(12);

  const MSXGeneralTextButtonSize(this.fontSize);

  final double fontSize;
}

/// 文字按钮下划线
enum MSXGeneralTextButtonUnderline {
  none,
  solid,
  dash,
}

/// 由 Style / enabled 推导出的文字色，供渲染与单测共用
class MSXGeneralTextButtonVisual {
  const MSXGeneralTextButtonVisual({required this.foreground});

  final Color foreground;

  static MSXGeneralTextButtonVisual resolve({
    required MSXColors colors,
    required MSXGeneralTextButtonStyle style,
    required bool enabled,
  }) {
    if (!enabled) {
      return MSXGeneralTextButtonVisual(foreground: colors.textDisable);
    }
    switch (style) {
      case MSXGeneralTextButtonStyle.black:
        return MSXGeneralTextButtonVisual(foreground: colors.textFirst);
      case MSXGeneralTextButtonStyle.gray:
        return MSXGeneralTextButtonVisual(foreground: colors.textSecond);
      case MSXGeneralTextButtonStyle.brand:
        return MSXGeneralTextButtonVisual(foreground: colors.main);
    }
  }
}

/// 设计系统文字按钮，还原 Figma ButtonText
///
/// 默认 Style=Black、Size=14、无下划线。后缀图标由业务传入，
/// 设计稿里的箭头 / 信息图标只是常用示例，不是唯一选项。
class MSXGeneralTextButton extends StatelessWidget {
  const MSXGeneralTextButton({
    super.key,
    required this.label,
    this.style = MSXGeneralTextButtonStyle.black,
    this.size = MSXGeneralTextButtonSize.s14,
    this.underline = MSXGeneralTextButtonUnderline.none,
    this.enabled = true,
    this.suffixIcon,
    this.onTap,
  });

  final String label;
  final MSXGeneralTextButtonStyle style;
  final MSXGeneralTextButtonSize size;
  final MSXGeneralTextButtonUnderline underline;
  final bool enabled;
  final Widget? suffixIcon;
  final VoidCallback? onTap;

  static const tapKey = Key('msx_general_text_button');

  @override
  Widget build(BuildContext context) {
    final visual = MSXGeneralTextButtonVisual.resolve(
      colors: context.cvColors(),
      style: style,
      enabled: enabled,
    );
    final textStyle = visual.foreground.s14W500.copyWith(
      fontSize: size.fontSize,
      height: 1.3,
      decoration: underline == MSXGeneralTextButtonUnderline.solid
          ? TextDecoration.underline
          : TextDecoration.none,
      decorationColor: visual.foreground,
    );

    return GestureDetector(
      key: tapKey,
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _label(textStyle, visual.foreground),
          if (suffixIcon != null) ...[
            const SizedBox(width: MSXUIConstants.spacing4),
            IconTheme(
              data: IconThemeData(
                color: visual.foreground,
                size: MSXUIConstants.px_12,
              ),
              child: SizedBox(
                width: MSXUIConstants.px_12,
                height: MSXUIConstants.px_12,
                child: suffixIcon,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _label(TextStyle textStyle, Color color) {
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
    );
    if (underline != MSXGeneralTextButtonUnderline.dash) {
      return text;
    }
    return CustomPaint(
      painter: _DashUnderlinePainter(color),
      child: text,
    );
  }
}

/// 文字按钮虚线下划线：贴文字底部绘制 2px 线段
class _DashUnderlinePainter extends CustomPainter {
  const _DashUnderlinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 2.0;
    const dashSpace = 2.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var startX = 0.0;
    final y = size.height - 1;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, y), Offset(startX + dashWidth, y), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashUnderlinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
