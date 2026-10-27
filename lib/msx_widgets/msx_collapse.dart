import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// FAQ 标题字号，对应设计稿 Size
enum MSXCollapseSize {
  /// 16 / medium
  md16,

  /// 18 / medium
  lg18,
}

/// 由 Size 推导的间距与字号，供渲染与单测共用
class MSXCollapseVisual {
  const MSXCollapseVisual({
    required this.titleSize,
    required this.horizontalPadding,
    required this.titleVerticalPadding,
    required this.titleIconGap,
    required this.bodyGap,
    required this.iconSize,
  });

  final double titleSize;
  final double horizontalPadding;
  final double titleVerticalPadding;
  final double titleIconGap;
  final double bodyGap;
  final double iconSize;

  static const lineHeight = 1.3;
  static const collapsedTextLines = 3;
  static const defaultTitle = 'Label Text';
  static const defaultSubtitle = 'Subtitle';
  static const defaultDescription =
      'This is a description text This is a description text This is a description text This is a description text This is a description text ';
  static const defaultText =
      'How to Earn Big as a Beginner on MSX.io How to Earn Big as a Beginner on MSX. How to Earn Big as a Beginner on MSX.io How to Earn Big as a Beginner on MSX.io How to Earn Big as a Beginn on MSX. How to Earn Big as a Begine on MSX.io How to Earn Big as a Beginner on MSX.io';
  static const expandLabel = 'Expand';
  static const collapseLabel = 'Collapse';
  static const ellipsis = '… ';

  static MSXCollapseVisual resolve({
    required MSXCollapseSize size,
  }) {
    return MSXCollapseVisual(
      titleSize: size == MSXCollapseSize.lg18
          ? MSXUIConstants.textSize18
          : MSXUIConstants.textSize16,
      horizontalPadding: MSXUIConstants.spacing16,
      titleVerticalPadding: MSXUIConstants.spacing24,
      titleIconGap: MSXUIConstants.spacing12,
      bodyGap: MSXUIConstants.spacing16,
      iconSize: MSXUIConstants.px_16,
    );
  }

  /// 收起时截断正文，为「… Expand」留出最后一行
  static String fitCollapsedBody({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required String actionLabel,
  }) {
    if (maxWidth <= 0 || text.isEmpty) {
      return '';
    }
    final suffix = '$ellipsis$actionLabel';
    final full = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: collapsedTextLines,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    if (!full.didExceedMaxLines) {
      return text;
    }

    var low = 0;
    var high = text.length;
    var best = '';
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      final candidate = text.substring(0, mid);
      final painter = TextPainter(
        text: TextSpan(text: candidate + suffix, style: style),
        maxLines: collapsedTextLines,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      if (painter.didExceedMaxLines) {
        high = mid - 1;
      } else {
        best = candidate;
        low = mid + 1;
      }
    }
    return best;
  }
}

/// 设计系统 Collapse，还原 Figma FAQ 下拉收起
///
/// 默认 Size=MD-16px、Expand=False、Jump=False。Jump 时右侧为 chevron-right，
/// 不展开正文。热区为整条标题行。
class MSXCollapse extends StatefulWidget {
  const MSXCollapse({
    super.key,
    this.title = MSXCollapseVisual.defaultTitle,
    this.description = MSXCollapseVisual.defaultDescription,
    this.subtitle,
    this.size = MSXCollapseSize.md16,
    this.expanded = false,
    this.jump = false,
    this.showDivider = true,
    this.onExpandedChanged,
    this.onJump,
  });

  /// 标题，16/18 medium
  final String title;

  /// Expand=True 时的说明，14 regular / secondary
  final String? description;

  /// 仅 LG + Expand 时展示，14 medium
  final String? subtitle;

  /// 对应 Size
  final MSXCollapseSize size;

  /// 对应 Expand
  final bool expanded;

  /// 对应 Jump；为 true 时不展开，走 [onJump]
  final bool jump;

  /// 底部分割线
  final bool showDivider;

  /// 展开状态变化；未传时组件内部切换
  final ValueChanged<bool>? onExpandedChanged;

  /// Jump=True 时的跳转
  final VoidCallback? onJump;

  static const rootKey = Key('msx_collapse');
  static const titleKey = Key('msx_collapse_title');
  static const subtitleKey = Key('msx_collapse_subtitle');
  static const descriptionKey = Key('msx_collapse_description');
  static const iconKey = Key('msx_collapse_icon');
  static const dividerKey = Key('msx_collapse_divider');
  static const headerKey = Key('msx_collapse_header');

  static const chevronDown = 'assets/images/icon/chevron_down.svg';
  static const chevronUp = 'assets/images/icon/chevron_up.svg';
  static const chevronRight = 'assets/images/icon/chevron_right.svg';

  @override
  State<MSXCollapse> createState() => _MSXCollapseState();
}

class _MSXCollapseState extends State<MSXCollapse> {
  late bool _expanded = widget.expanded;

  @override
  void didUpdateWidget(MSXCollapse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) {
      _expanded = widget.expanded;
    }
  }

  bool get _showBody => !widget.jump && _expanded;

  String get _iconAsset {
    if (widget.jump) {
      return MSXCollapse.chevronRight;
    }
    return _expanded ? MSXCollapse.chevronUp : MSXCollapse.chevronDown;
  }

  void _onHeaderTap() {
    if (widget.jump) {
      widget.onJump?.call();
      return;
    }
    final next = !_expanded;
    if (widget.onExpandedChanged != null) {
      widget.onExpandedChanged!(next);
    } else if (mounted) {
      setState(() => _expanded = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXCollapseVisual.resolve(size: widget.size);
    final titleStyle = (widget.size == MSXCollapseSize.lg18
            ? colors.textFirst.s18W500
            : colors.textFirst.s16W500)
        .copyWith(height: MSXCollapseVisual.lineHeight);
    final showSubtitle = _showBody &&
        widget.size == MSXCollapseSize.lg18 &&
        widget.subtitle != null &&
        widget.subtitle!.isNotEmpty;
    final showDescription = _showBody &&
        widget.description != null &&
        widget.description!.isNotEmpty;

    // 标题行 + 可选正文 + 底部分割线；左右 16，标题区上下 24
    return Column(
      key: MSXCollapse.rootKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          key: MSXCollapse.headerKey,
          behavior: HitTestBehavior.opaque,
          onTap: _onHeaderTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              visual.horizontalPadding,
              visual.titleVerticalPadding,
              visual.horizontalPadding,
              showDescription || showSubtitle ? 0 : visual.titleVerticalPadding,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    key: MSXCollapse.titleKey,
                    style: titleStyle,
                  ),
                ),
                SizedBox(width: visual.titleIconGap),
                SvgPicture.asset(
                  _iconAsset,
                  key: MSXCollapse.iconKey,
                  width: visual.iconSize,
                  height: visual.iconSize,
                  fit: BoxFit.contain,
                  theme: SvgTheme(currentColor: colors.textFirst),
                ),
              ],
            ),
          ),
        ),
        if (showDescription || showSubtitle)
          Padding(
            padding: EdgeInsets.fromLTRB(
              visual.horizontalPadding,
              visual.bodyGap,
              visual.horizontalPadding,
              visual.titleVerticalPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showSubtitle) ...[
                  Text(
                    widget.subtitle!,
                    key: MSXCollapse.subtitleKey,
                    style: colors.textFirst.s14W500
                        .copyWith(height: MSXCollapseVisual.lineHeight),
                  ),
                  const SizedBox(height: MSXUIConstants.spacing4),
                ],
                if (showDescription)
                  Text(
                    widget.description!,
                    key: MSXCollapse.descriptionKey,
                    style: colors.textSecond.s14W400
                        .copyWith(height: MSXCollapseVisual.lineHeight),
                  ),
              ],
            ),
          ),
        if (widget.showDivider)
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MSXUIConstants.spacing16,
            ),
            child: MSXCommonDividerLine(key: MSXCollapse.dividerKey),
          ),
      ],
    );
  }
}

/// 文本展开，对应设计稿 Collapse item
///
/// Arrow=False 时收起在文末挂下划线 Expand，展开后挂 Collapse。
/// Arrow=True 时右下角 16 箭头。热区为整段文本。
class MSXCollapseText extends StatefulWidget {
  const MSXCollapseText({
    super.key,
    this.text = MSXCollapseVisual.defaultText,
    this.expanded = false,
    this.arrow = false,
    this.expandLabel = MSXCollapseVisual.expandLabel,
    this.collapseLabel = MSXCollapseVisual.collapseLabel,
    this.onExpandedChanged,
  });

  final String text;
  final bool expanded;
  final bool arrow;
  final String expandLabel;
  final String collapseLabel;
  final ValueChanged<bool>? onExpandedChanged;

  static const rootKey = Key('msx_collapse_text');
  static const bodyKey = Key('msx_collapse_text_body');
  static const actionKey = Key('msx_collapse_text_action');
  static const iconKey = Key('msx_collapse_text_icon');

  @override
  State<MSXCollapseText> createState() => _MSXCollapseTextState();
}

class _MSXCollapseTextState extends State<MSXCollapseText> {
  late bool _expanded = widget.expanded;

  @override
  void didUpdateWidget(MSXCollapseText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) {
      _expanded = widget.expanded;
    }
  }

  void _toggle() {
    final next = !_expanded;
    if (widget.onExpandedChanged != null) {
      widget.onExpandedChanged!(next);
    } else if (mounted) {
      setState(() => _expanded = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final bodyStyle =
        colors.textFirst.s14W400.copyWith(height: MSXCollapseVisual.lineHeight);
    final actionStyle = colors.textFirst.s14W500.copyWith(
      height: MSXCollapseVisual.lineHeight,
      decoration: _expanded ? TextDecoration.none : TextDecoration.underline,
      decorationColor: colors.textFirst,
    );

    return GestureDetector(
      key: MSXCollapseText.rootKey,
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing16,
        ),
        child: widget.arrow
            ? _arrowBody(colors, bodyStyle)
            : _linkBody(
                bodyStyle,
                actionStyle,
              ),
      ),
    );
  }

  /// 无箭头：收起为正文 + … Expand，展开为全文 + Collapse
  Widget _linkBody(TextStyle bodyStyle, TextStyle actionStyle) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actionLabel =
            _expanded ? widget.collapseLabel : widget.expandLabel;
        final body = _expanded
            ? widget.text
            : MSXCollapseVisual.fitCollapsedBody(
                text: widget.text,
                style: bodyStyle,
                maxWidth: constraints.maxWidth,
                actionLabel: widget.expandLabel,
              );
        return Text.rich(
          key: MSXCollapseText.bodyKey,
          TextSpan(
            children: [
              TextSpan(text: body, style: bodyStyle),
              if (!_expanded)
                TextSpan(
                  text: MSXCollapseVisual.ellipsis,
                  style: bodyStyle,
                ),
              if (_expanded) TextSpan(text: ' ', style: bodyStyle),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Text(
                  actionLabel,
                  key: MSXCollapseText.actionKey,
                  style: actionStyle,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 有箭头：正文最多 3 行，16 箭头贴右下
  Widget _arrowBody(MSXColors colors, TextStyle bodyStyle) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: MSXUIConstants.px_20),
          child: Text(
            widget.text,
            key: MSXCollapseText.bodyKey,
            maxLines: _expanded ? null : MSXCollapseVisual.collapsedTextLines,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: bodyStyle,
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: SvgPicture.asset(
            _expanded ? MSXCollapse.chevronUp : MSXCollapse.chevronDown,
            key: MSXCollapseText.iconKey,
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            fit: BoxFit.contain,
            theme: SvgTheme(currentColor: colors.textFirst),
          ),
        ),
      ],
    );
  }
}
