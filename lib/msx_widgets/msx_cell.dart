import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_badge.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';

/// 单元格形态，对应设计稿 Type=Cell / Cell Title
enum MSXCellKind {
  /// 常规列表行
  cell,

  /// 分组标题
  title,
}

/// Title 字阶，对应设计稿 Name style
enum MSXCellTitleStyle {
  /// 14 / tertiary，高度 48
  secondary,

  /// 18 / medium，高度 64
  prominent,
}

/// Multi Select 状态，对应设计稿 SuffixMultiSelect / Status
enum MSXCellMultiSelectStatus {
  /// circle-filled-success
  active,

  /// circle-inactive
  inactive,
}

/// 由 Kind / Description / Title style 推导的间距与高度，供渲染与单测共用
class MSXCellVisual {
  const MSXCellVisual({
    required this.padding,
    required this.minHeight,
    required this.prefixGap,
    required this.suffixGap,
  });

  /// 单元格内边距：默认 16，Description 为 16/10，Title 为 16/16/16/8
  final EdgeInsets padding;

  /// 设计稿固定行高：56 / 62 / 48 / 64
  final double minHeight;

  /// Prefix 与标题间距 8
  final double prefixGap;

  /// 标题区与 Suffix 间距 12
  final double suffixGap;

  static const prefixSize = MSXUIConstants.px_24;
  static const arrowSize = MSXUIConstants.px_16;
  static const iconSize = MSXUIConstants.px_20;
  static const expandSize = MSXUIConstants.px_16;
  static const multiSelectSize = MSXUIConstants.px_20;
  static const tagHeight = MSXUIConstants.px_20;
  static const titleDescGap = MSXUIConstants.spacing2;
  static const suffixItemGap = MSXUIConstants.spacing8;
  static const suffixIconArrowGap = MSXUIConstants.spacing4;
  static const lineHeight = 1.3;

  static const defaultTitle = 'Option';
  static const defaultGroupTitle = 'Group';
  static const defaultDescription = 'Description';
  static const defaultSuffixText = 'Text';
  static const defaultSuffixSubtitle = 'Subtitle';
  static const defaultTag = 'Tag';
  static const defaultButton = 'Button';

  static MSXCellVisual resolve({
    required MSXCellKind kind,
    required bool hasDescription,
    required MSXCellTitleStyle titleStyle,
  }) {
    if (kind == MSXCellKind.title) {
      return MSXCellVisual(
        padding: const EdgeInsets.fromLTRB(
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing8,
        ),
        minHeight: titleStyle == MSXCellTitleStyle.prominent
            ? MSXUIConstants.px_64
            : MSXUIConstants.px_48,
        prefixGap: 0,
        suffixGap: 0,
      );
    }
    if (hasDescription) {
      return const MSXCellVisual(
        padding: EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing16,
          vertical: MSXUIConstants.spacing10,
        ),
        minHeight: MSXUIConstants.px_62,
        prefixGap: MSXUIConstants.spacing8,
        suffixGap: MSXUIConstants.spacing12,
      );
    }
    return const MSXCellVisual(
      padding: EdgeInsets.all(MSXUIConstants.spacing16),
      minHeight: MSXUIConstants.px_56,
      prefixGap: MSXUIConstants.spacing8,
      suffixGap: MSXUIConstants.spacing12,
    );
  }
}

/// Suffix 组合，对应设计稿 Cell/Suffix 的独立开关
class MSXCellSuffix {
  const MSXCellSuffix({
    this.arrow = false,
    this.icon = false,
    this.text,
    this.subtitle,
    this.tag,
    this.showSwitch = false,
    this.switchValue = false,
    this.onSwitchChanged,
    this.multiSelect,
    this.buttonText,
    this.iconWidget,
    this.onIconTap,
    this.onTagTap,
    this.onButtonTap,
    this.onMultiSelectTap,
  });

  /// 仅右箭头
  const MSXCellSuffix.arrow()
      : arrow = true,
        icon = false,
        text = null,
        subtitle = null,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  /// 仅复制图标
  const MSXCellSuffix.icon({this.iconWidget, this.onIconTap})
      : arrow = false,
        icon = true,
        text = null,
        subtitle = null,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        buttonText = null,
        onTagTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  /// Icon+Arrow：上升箭头 + 右箭头
  const MSXCellSuffix.upArrow()
      : arrow = true,
        icon = true,
        text = null,
        subtitle = null,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  const MSXCellSuffix.text(this.text, {this.arrow = false})
      : icon = false,
        subtitle = null,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  const MSXCellSuffix.subtitle(
    this.subtitle, {
    this.text,
  })  : arrow = false,
        icon = false,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  const MSXCellSuffix.tag(this.tag, {this.arrow = false, this.onTagTap})
      : icon = false,
        text = null,
        subtitle = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  const MSXCellSuffix.toggle({
    required this.switchValue,
    required this.onSwitchChanged,
    this.text,
  })  : arrow = false,
        icon = false,
        subtitle = null,
        tag = null,
        showSwitch = true,
        multiSelect = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onButtonTap = null,
        onMultiSelectTap = null;

  const MSXCellSuffix.multiSelect({
    this.multiSelect = MSXCellMultiSelectStatus.active,
    this.onMultiSelectTap,
  })  : arrow = false,
        icon = false,
        text = null,
        subtitle = null,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        buttonText = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onButtonTap = null;

  const MSXCellSuffix.button(this.buttonText, {this.onButtonTap})
      : arrow = false,
        icon = false,
        text = null,
        subtitle = null,
        tag = null,
        showSwitch = false,
        switchValue = false,
        onSwitchChanged = null,
        multiSelect = null,
        iconWidget = null,
        onIconTap = null,
        onTagTap = null,
        onMultiSelectTap = null;

  /// 对应 Suffix / arrow
  final bool arrow;

  /// 对应 Suffix / Icon；与 [arrow] 同时为 true 时展示 up + chevron
  final bool icon;

  /// 对应 Suffix / Text，14 / secondary；与 subtitle 同在时降为 12
  final String? text;

  /// 对应 Suffix / Subtitle，14 / first
  final String? subtitle;

  /// 对应 Suffix / Tag
  final String? tag;

  /// 对应 Suffix / Switch
  final bool showSwitch;
  final bool switchValue;
  final ValueChanged<bool>? onSwitchChanged;

  /// 对应 Suffix / Multi Select；null 不展示
  final MSXCellMultiSelectStatus? multiSelect;

  /// 对应 Suffix / Button
  final String? buttonText;

  /// 覆盖默认 copy / up 图标
  final Widget? iconWidget;
  final VoidCallback? onIconTap;
  final VoidCallback? onTagTap;
  final VoidCallback? onButtonTap;
  final VoidCallback? onMultiSelectTap;

  bool get hasText => text != null && text!.isNotEmpty;

  bool get hasSubtitle => subtitle != null && subtitle!.isNotEmpty;

  bool get hasTag => tag != null && tag!.isNotEmpty;

  bool get hasButton => buttonText != null && buttonText!.isNotEmpty;

  bool get isVisible =>
      arrow ||
      icon ||
      hasText ||
      hasSubtitle ||
      hasTag ||
      showSwitch ||
      multiSelect != null ||
      hasButton;
}

/// 设计系统 Cell 单元格，还原 Figma MSX Cell
///
/// 默认 Type=Cell、Title=Option、Badge 红点。Description 时上下 padding 改为 10、
/// 高度 62，并隐藏红点。Click=on 或按压时使用 [MSXColors.cellClick]。
class MSXCell extends StatefulWidget {
  const MSXCell({
    super.key,
    this.title = MSXCellVisual.defaultTitle,
    this.description,
    this.showBadge = true,
    this.showPrefixIcon = false,
    this.prefixIcon,
    this.suffix,
    this.click = false,
    this.onTap,
    this.onPrefixTap,
  })  : kind = MSXCellKind.cell,
        titleStyle = MSXCellTitleStyle.secondary,
        expand = false,
        collapse = false;

  /// 分组标题，对应设计稿 Cell Title
  const MSXCell.title({
    super.key,
    this.title = MSXCellVisual.defaultGroupTitle,
    this.titleStyle = MSXCellTitleStyle.secondary,
    this.expand = false,
    this.collapse = false,
    this.click = false,
    this.onTap,
  })  : kind = MSXCellKind.title,
        description = null,
        showBadge = false,
        showPrefixIcon = false,
        prefixIcon = null,
        suffix = null,
        onPrefixTap = null;

  /// Cell 或 Title
  final MSXCellKind kind;

  /// 左侧主文案
  final String title;

  /// 对应 Description=True；有值时使用 12 / secondary
  final String? description;

  /// 无 Description 时默认展示 6px 红点，对齐设计稿默认实例
  final bool showBadge;

  /// 对应 Prefix Icon=True，默认 growth-chart 24
  final bool showPrefixIcon;

  /// 覆盖默认前缀图标
  final Widget? prefixIcon;

  /// 右侧 Suffix 组合；null 或全关时不占位
  final MSXCellSuffix? suffix;

  /// Title 字阶，仅 Title 生效
  final MSXCellTitleStyle titleStyle;

  /// Prominent 时展示 chevron-up
  final bool expand;

  /// Prominent 时展示 chevron-down；[expand] 优先
  final bool collapse;

  /// 对应 Click=on，强制 cellClick 底
  final bool click;

  /// 整行热区
  final VoidCallback? onTap;

  /// 前缀图标独立热区
  final VoidCallback? onPrefixTap;

  static const rootKey = Key('msx_cell');
  static const titleKey = Key('msx_cell_title');
  static const descriptionKey = Key('msx_cell_description');
  static const prefixKey = Key('msx_cell_prefix');
  static const suffixKey = Key('msx_cell_suffix');
  static const badgeKey = Key('msx_cell_badge');
  static const arrowKey = Key('msx_cell_arrow');
  static const iconKey = Key('msx_cell_icon');
  static const upKey = Key('msx_cell_up');
  static const tagKey = Key('msx_cell_tag');
  static const switchKey = Key('msx_cell_switch');
  static const multiSelectKey = Key('msx_cell_multi_select');
  static const buttonKey = Key('msx_cell_button');
  static const subtitleKey = Key('msx_cell_subtitle');
  static const suffixTextKey = Key('msx_cell_suffix_text');
  static const expandKey = Key('msx_cell_expand');

  static const prefixIconAsset = 'assets/images/icon/growth_chart.svg';
  static const arrowAsset = 'assets/images/icon/chevron_right.svg';
  static const copyAsset = 'assets/images/icon/copy.svg';
  static const upAsset = 'assets/images/icon/arrow_up.svg';
  static const expandAsset = 'assets/images/icon/chevron_up.svg';
  static const collapseAsset = 'assets/images/icon/chevron_down.svg';
  static const multiSelectActiveAsset =
      'assets/images/icon/circle_filled_success.svg';
  static const multiSelectInactiveAsset =
      'assets/images/icon/circle_inactive.svg';

  @override
  State<MSXCell> createState() => _MSXCellState();
}

class _MSXCellState extends State<MSXCell> {
  bool _pressed = false;

  bool get _hasDescription {
    final description = widget.description;
    return description != null && description.isNotEmpty;
  }

  bool get _hasPrefix => widget.showPrefixIcon || widget.prefixIcon != null;

  bool get _showBadge =>
      widget.kind == MSXCellKind.cell && widget.showBadge && !_hasDescription;

  bool get _hasSuffix => widget.suffix?.isVisible == true;

  bool get _highlighted => widget.click || _pressed;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXCellVisual.resolve(
      kind: widget.kind,
      hasDescription: _hasDescription,
      titleStyle: widget.titleStyle,
    );

    // 整行：左 prefix / 中标题 / 右 suffix；Click 或按压铺 cellClick。
    // heightFactor 让行高跟随内容，避免被 Scaffold 等父级纵向拉满。
    Widget body = Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: Container(
        key: MSXCell.rootKey,
        width: double.infinity,
        constraints: BoxConstraints(minHeight: visual.minHeight),
        color: _highlighted ? colors.cellClick : Colors.transparent,
        padding: visual.padding,
        child: widget.kind == MSXCellKind.title
            ? _buildTitle(colors)
            : _buildCell(colors, visual),
      ),
    );

    if (widget.onTap != null) {
      body = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: body,
      );
    }

    return body;
  }

  /// 分组标题：Secondary 14 tertiary；Prominent 18 medium，可带展开/收起
  Widget _buildTitle(MSXColors colors) {
    final isProminent = widget.titleStyle == MSXCellTitleStyle.prominent;
    final showChevron = isProminent && (widget.expand || widget.collapse);
    final style = isProminent
        ? colors.textFirst.s18W500.copyWith(height: MSXCellVisual.lineHeight)
        : colors.textThird.s14W400.copyWith(height: MSXCellVisual.lineHeight);

    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: isProminent
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
            child: Text(
              widget.title,
              key: MSXCell.titleKey,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ),
        if (showChevron) ...[
          const SizedBox(width: MSXUIConstants.spacing16),
          _asset(
            widget.expand ? MSXCell.expandAsset : MSXCell.collapseAsset,
            MSXCellVisual.expandSize,
            colors.textFirst,
            key: MSXCell.expandKey,
          ),
        ],
      ],
    );
  }

  /// 常规行：可选 24 prefix、标题/描述、右侧 Suffix
  Widget _buildCell(MSXColors colors, MSXCellVisual visual) {
    return Row(
      children: [
        if (_hasPrefix) ...[
          _buildPrefix(colors),
          SizedBox(width: visual.prefixGap),
        ],
        Expanded(child: _buildLabel(colors)),
        if (_hasSuffix) ...[
          SizedBox(width: visual.suffixGap),
          Flexible(
            fit: FlexFit.loose,
            child: Align(
              alignment: Alignment.centerRight,
              child: _MSXCellSuffixBar(suffix: widget.suffix!),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPrefix(MSXColors colors) {
    Widget icon = SizedBox(
      key: MSXCell.prefixKey,
      width: MSXCellVisual.prefixSize,
      height: MSXCellVisual.prefixSize,
      child: widget.prefixIcon ??
          _asset(
            MSXCell.prefixIconAsset,
            MSXCellVisual.prefixSize,
            colors.textFirst,
          ),
    );
    if (widget.onPrefixTap != null) {
      icon = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPrefixTap,
        child: icon,
      );
    }
    return icon;
  }

  /// 无描述时红点顶对齐跟在标题右侧，不压字；有描述时上下堆叠 gap 2
  Widget _buildLabel(MSXColors colors) {
    final titleStyle =
        colors.textFirst.s16W400.copyWith(height: MSXCellVisual.lineHeight);
    final title = Text(
      widget.title,
      key: MSXCell.titleKey,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: titleStyle,
    );

    if (_hasDescription) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          title,
          const SizedBox(height: MSXCellVisual.titleDescGap),
          Text(
            widget.description!,
            key: MSXCell.descriptionKey,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: colors.textSecond.s12W400
                .copyWith(height: MSXCellVisual.lineHeight),
          ),
        ],
      );
    }

    if (!_showBadge) {
      return title;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const badgeExtent = MSXUIConstants.spacing2 + MSXUIConstants.px_6;
        final titleMaxWidth = constraints.maxWidth > badgeExtent
            ? constraints.maxWidth - badgeExtent
            : 0.0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: titleMaxWidth),
              child: title,
            ),
            const Padding(
              key: MSXCell.badgeKey,
              padding: EdgeInsets.only(left: MSXUIConstants.spacing2),
              child: MSXBadge(),
            ),
          ],
        );
      },
    );
  }

  Widget _asset(String path, double size, Color color, {Key? key}) {
    return SvgPicture.asset(
      path,
      key: key,
      width: size,
      height: size,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: color),
    );
  }
}

/// Suffix 条：按设计稿顺序拼 Tag / 文案 / 图标 / 箭头 / Switch / MultiSelect / Button
class _MSXCellSuffixBar extends StatelessWidget {
  const _MSXCellSuffixBar({required this.suffix});

  final MSXCellSuffix suffix;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final items = <Widget>[];

    if (suffix.hasTag) {
      items.add(_tag(colors));
    }
    if (suffix.hasSubtitle && suffix.hasText) {
      items.add(Flexible(fit: FlexFit.loose, child: _textColumn(colors)));
    } else if (suffix.hasSubtitle) {
      items.add(
        Flexible(
          fit: FlexFit.loose,
          child: _plainText(
            suffix.subtitle!,
            colors.textFirst.s14W400.copyWith(height: MSXCellVisual.lineHeight),
            MSXCell.subtitleKey,
          ),
        ),
      );
    } else if (suffix.hasText) {
      items.add(
        Flexible(
          fit: FlexFit.loose,
          child: _plainText(
            suffix.text!,
            colors.textSecond.s14W400
                .copyWith(height: MSXCellVisual.lineHeight),
            MSXCell.suffixTextKey,
          ),
        ),
      );
    }
    if (suffix.icon || suffix.arrow) {
      items.add(_icons(colors));
    }
    if (suffix.showSwitch) {
      items.add(
        SizedBox(
          key: MSXCell.switchKey,
          child: MSXJCSwitch(
            value: suffix.switchValue,
            onToggle: suffix.onSwitchChanged ?? (_) {},
            size: MSXSwitchSize.s24,
          ),
        ),
      );
    }
    if (suffix.multiSelect != null) {
      items.add(
        MSXCellMultiSelect(
          key: MSXCell.multiSelectKey,
          status: suffix.multiSelect!,
          onTap: suffix.onMultiSelectTap,
        ),
      );
    }
    if (suffix.hasButton) {
      items.add(
        MSXGeneralButton(
          key: MSXCell.buttonKey,
          label: suffix.buttonText,
          style: MSXGeneralButtonStyle.primary,
          size: MSXGeneralButtonSize.s24,
          onTap: suffix.onButtonTap,
        ),
      );
    }

    return Row(
      key: MSXCell.suffixKey,
      mainAxisSize: MainAxisSize.min,
      children: _spaced(items, MSXCellVisual.suffixItemGap),
    );
  }

  Widget _textColumn(MSXColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        _plainText(
          suffix.subtitle!,
          colors.textFirst.s14W400.copyWith(height: MSXCellVisual.lineHeight),
          MSXCell.subtitleKey,
        ),
        const SizedBox(height: MSXCellVisual.titleDescGap),
        _plainText(
          suffix.text!,
          colors.textSecond.s12W400.copyWith(height: MSXCellVisual.lineHeight),
          MSXCell.suffixTextKey,
        ),
      ],
    );
  }

  Widget _plainText(String value, TextStyle style, Key key) {
    return Text(
      value,
      key: key,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      style: style,
    );
  }

  Widget _tag(MSXColors colors) {
    Widget tag = Container(
      key: MSXCell.tagKey,
      height: MSXCellVisual.tagHeight,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing4),
      decoration: BoxDecoration(
        color: colors.btnSoft,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
      ),
      alignment: Alignment.center,
      child: Text(
        suffix.tag!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style:
            colors.textFirst.s12W400.copyWith(height: MSXCellVisual.lineHeight),
      ),
    );
    if (suffix.onTagTap != null) {
      tag = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: suffix.onTagTap,
        child: tag,
      );
    }
    return tag;
  }

  /// Icon+Arrow 为 up 20 + chevron 16；仅 Icon 为 copy 20
  Widget _icons(MSXColors colors) {
    final showUp = suffix.icon && suffix.arrow;
    final children = <Widget>[];
    if (suffix.icon) {
      Widget icon = suffix.iconWidget ??
          _asset(
            showUp ? MSXCell.upAsset : MSXCell.copyAsset,
            MSXCellVisual.iconSize,
            colors.textFirst,
            key: showUp ? MSXCell.upKey : MSXCell.iconKey,
          );
      if (suffix.onIconTap != null) {
        icon = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: suffix.onIconTap,
          child: icon,
        );
      }
      children.add(icon);
    }
    if (suffix.arrow) {
      children.add(
        _asset(
          MSXCell.arrowAsset,
          MSXCellVisual.arrowSize,
          colors.textFirst,
          key: MSXCell.arrowKey,
        ),
      );
    }
    final gap =
        showUp ? MSXCellVisual.suffixIconArrowGap : MSXCellVisual.suffixItemGap;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: _spaced(children, gap),
    );
  }

  Widget _asset(String path, double size, Color color, {Key? key}) {
    return SvgPicture.asset(
      path,
      key: key,
      width: size,
      height: size,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: color),
    );
  }

  List<Widget> _spaced(List<Widget> items, double gap) {
    if (items.length <= 1) {
      return items;
    }
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        out.add(SizedBox(width: gap));
      }
      out.add(items[i]);
    }
    return out;
  }
}

/// Multi Select 独立图标，对应设计稿 Cell/SuffixMultiSelect
class MSXCellMultiSelect extends StatelessWidget {
  const MSXCellMultiSelect({
    super.key,
    this.status = MSXCellMultiSelectStatus.active,
    this.onTap,
  });

  /// Active 为实心勾选，Inactive 为空心圆
  final MSXCellMultiSelectStatus status;

  /// 20 图标热区
  final VoidCallback? onTap;

  static const rootKey = Key('msx_cell_multi_select_item');

  bool get isActive => status == MSXCellMultiSelectStatus.active;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    Widget icon = SvgPicture.asset(
      isActive
          ? MSXCell.multiSelectActiveAsset
          : MSXCell.multiSelectInactiveAsset,
      width: MSXCellVisual.multiSelectSize,
      height: MSXCellVisual.multiSelectSize,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: colors.textFirst),
    );
    icon = SizedBox(
      key: rootKey,
      width: MSXCellVisual.multiSelectSize,
      height: MSXCellVisual.multiSelectSize,
      child: icon,
    );
    if (onTap != null) {
      icon = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: icon,
      );
    }
    return icon;
  }
}
