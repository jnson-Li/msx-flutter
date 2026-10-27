import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// AlertTop 风格，对应设计稿 Style
enum MSXAlertTopStyle {
  /// 灰色功能底，中性提示
  normal,

  /// 品牌功能底
  brand,

  /// 橙色功能底
  warning,

  /// 红色功能底，标题和正文使用错误色
  error,
}

/// 由 Style 推导出的颜色，供渲染与单测共用
class MSXAlertTopVisual {
  const MSXAlertTopVisual({
    required this.background,
    required this.foreground,
    required this.iconColor,
    required this.actionColor,
  });

  final Color background;
  final Color foreground;
  final Color iconColor;
  final Color actionColor;

  static MSXAlertTopVisual resolve({
    required MSXColors colors,
    required MSXAlertTopStyle style,
  }) {
    switch (style) {
      case MSXAlertTopStyle.brand:
        return MSXAlertTopVisual(
          background: colors.bgBrand,
          foreground: colors.textFirst,
          iconColor: colors.textSuccess,
          actionColor: colors.textFirst,
        );
      case MSXAlertTopStyle.warning:
        return MSXAlertTopVisual(
          background: colors.bgOrange,
          foreground: colors.textFirst,
          iconColor: colors.textWarning,
          actionColor: colors.textFirst,
        );
      case MSXAlertTopStyle.error:
        return MSXAlertTopVisual(
          background: colors.bgRed,
          foreground: colors.textError,
          iconColor: colors.textError,
          actionColor: colors.textFirst,
        );
      case MSXAlertTopStyle.normal:
        return MSXAlertTopVisual(
          background: colors.bgGray,
          foreground: colors.textFirst,
          iconColor: colors.textFirst,
          actionColor: colors.textFirst,
        );
    }
  }
}

/// 设计系统 AlertTop 吸顶警示，还原 Figma MSX Alert
///
/// 默认 Style=Normal、Jump=False、Expand=False。标题单行截断；
/// 正文默认 1 行，[expandable] 展开后最多 3 行。
class MSXAlertTop extends StatefulWidget {
  const MSXAlertTop({
    super.key,
    this.style = MSXAlertTopStyle.normal,
    this.title,
    this.description,
    this.showIcon = true,
    this.showClose = true,
    this.showButton = false,
    this.buttonText,
    this.jump = false,
    this.expandable = false,
    this.expanded,
    this.onClose,
    this.onJump,
    this.onButtonTap,
    this.onExpandChanged,
  });

  final MSXAlertTopStyle style;
  final String? title;
  final String? description;
  final bool showIcon;
  final bool showClose;
  final bool showButton;
  final String? buttonText;

  /// 右侧展示跳转箭头；无其他操作时整条可点
  final bool jump;

  /// 右侧展示展开箭头，正文可在 1 行与 3 行之间切换
  final bool expandable;

  /// 受控展开态；为空时由组件内部维护
  final bool? expanded;
  final VoidCallback? onClose;
  final VoidCallback? onJump;
  final VoidCallback? onButtonTap;
  final ValueChanged<bool>? onExpandChanged;

  static const closeButtonKey = Key('msx_alert_top_close');
  static const jumpButtonKey = Key('msx_alert_top_jump');
  static const expandButtonKey = Key('msx_alert_top_expand');
  static const moreButtonKey = Key('msx_alert_top_more');

  @override
  State<MSXAlertTop> createState() => _MSXAlertTopState();
}

class _MSXAlertTopState extends State<MSXAlertTop> {
  static const _iconInfo = 'assets/images/icon/circle_filled_info.svg';
  static const _iconClose = 'assets/images/icon/close.svg';
  static const _iconChevronRight = 'assets/images/icon/chevron_right.svg';
  static const _iconChevronDown = 'assets/images/icon/chevron_down.svg';
  static const _iconChevronUp = 'assets/images/icon/chevron_up.svg';
  static const _iconArrowRight = 'assets/images/icon/arrow_right.svg';

  bool _internalExpanded = false;

  bool get _expanded => widget.expanded ?? _internalExpanded;

  bool get _hasTitle => widget.title != null && widget.title!.isNotEmpty;

  bool get _hasDescription =>
      widget.description != null && widget.description!.isNotEmpty;

  /// 有文字按钮时，跳转只落在右侧箭头，避免误触
  bool get _jumpWholeBar =>
      widget.jump && !widget.showButton && !widget.expandable;

  @override
  Widget build(BuildContext context) {
    final visual = MSXAlertTopVisual.resolve(
      colors: context.cvColors(),
      style: widget.style,
    );
    // Jump 时文案与右侧箭头垂直居中；左侧图标始终贴标题第一行
    final centerActions = widget.jump && !widget.expandable;

    // 吸顶条：左右 16、上下 8，图标与文案间距 8
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing16,
        vertical: MSXUIConstants.spacing8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showIcon) ...[
            _prefixIcon(visual),
            const SizedBox(width: MSXUIConstants.spacing8),
          ],
          Expanded(
            child: Row(
              crossAxisAlignment: centerActions
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Expanded(child: _textBlock(visual)),
                if (_hasTrailing) ...[
                  const SizedBox(width: MSXUIConstants.spacing8),
                  _trailing(visual),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return ColoredBox(
      color: visual.background,
      child: _jumpWholeBar
          ? GestureDetector(
              key: MSXAlertTop.jumpButtonKey,
              behavior: HitTestBehavior.opaque,
              onTap: widget.onJump,
              child: content,
            )
          : content,
    );
  }

  bool get _hasTrailing => widget.jump || widget.expandable || widget.showClose;

  /// 左侧 16 图标放进 20 高容器，和标题第一行对齐
  Widget _prefixIcon(MSXAlertTopVisual visual) {
    return SizedBox(
      width: MSXUIConstants.px_16,
      height: MSXUIConstants.px_20,
      child: Center(
        child: _svg(_iconInfo, visual.iconColor, MSXUIConstants.px_16),
      ),
    );
  }

  Widget _textBlock(MSXAlertTopVisual visual) {
    final buttonGap = widget.style == MSXAlertTopStyle.error ||
            widget.style == MSXAlertTopStyle.warning
        ? MSXUIConstants.spacing12
        : MSXUIConstants.spacing8;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasTitle)
          Text(
            widget.title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: visual.foreground.s14W500.copyWith(height: 1.3),
          ),
        if (_hasDescription) ...[
          if (_hasTitle) const SizedBox(height: MSXUIConstants.spacing4),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
            child: Text(
              widget.description!,
              maxLines: _expanded ? 3 : 1,
              overflow: TextOverflow.ellipsis,
              style: visual.foreground.s12W400.copyWith(height: 1.3),
            ),
          ),
        ],
        if (widget.showButton) ...[
          SizedBox(height: buttonGap),
          _moreButton(visual),
        ],
      ],
    );
  }

  Widget _moreButton(MSXAlertTopVisual visual) {
    return GestureDetector(
      key: MSXAlertTop.moreButtonKey,
      behavior: HitTestBehavior.opaque,
      onTap: widget.onButtonTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.buttonText ?? 'More',
            style: visual.actionColor.s14W500.copyWith(height: 1.3),
          ),
          const SizedBox(width: MSXUIConstants.spacing4),
          _svg(_iconArrowRight, visual.actionColor, MSXUIConstants.px_12),
        ],
      ),
    );
  }

  /// 右侧操作：Jump > Expand > Close，三者按设计互斥优先
  Widget _trailing(MSXAlertTopVisual visual) {
    final Widget icon;
    final VoidCallback? onTap;
    final Key? key;
    if (widget.jump) {
      icon = _svg(_iconChevronRight, visual.actionColor, MSXUIConstants.px_16);
      onTap = _jumpWholeBar ? null : widget.onJump;
      key = _jumpWholeBar ? null : MSXAlertTop.jumpButtonKey;
    } else if (widget.expandable) {
      icon = _svg(
        _expanded ? _iconChevronUp : _iconChevronDown,
        visual.actionColor,
        MSXUIConstants.px_16,
      );
      onTap = _toggleExpanded;
      key = MSXAlertTop.expandButtonKey;
    } else {
      icon = _svg(_iconClose, visual.actionColor, MSXUIConstants.px_16);
      onTap = widget.onClose;
      key = MSXAlertTop.closeButtonKey;
    }

    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
        child: icon,
      ),
    );
  }

  void _toggleExpanded() {
    final next = !_expanded;
    if (widget.expanded == null) {
      setState(() => _internalExpanded = next);
    }
    widget.onExpandChanged?.call(next);
  }

  Widget _svg(String path, Color color, double size) {
    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      theme: SvgTheme(currentColor: color),
    );
  }
}
