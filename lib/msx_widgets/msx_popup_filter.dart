import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:msx/msx_widgets/msx_selector.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';

/// 筛选面板类型，对应设计稿 PopupFilter Type
enum MSXPopupFilterType {
  /// 单选，选中右侧 20 勾
  selected,

  /// 多选，未选为 20 空心圆
  multiSelect,

  /// 跳转，右侧 16 箭头
  jump,

  /// 行尾 Switch
  filterSwitch,

  /// 描边选项卡
  outlined,

  /// 28 币种单选
  coin,

  /// 28 币种多选
  multiCoin,

  /// 28 国旗 + 可选区号
  country,

  /// 只读标题 + 段落
  display,

  /// 分组 Selector 芯片
  selector,

  /// 多列级联，指南标注 Flutter
  cascading,

  /// 自定义插槽
  slot,
}

/// 前缀图标尺寸，对应 PopupFilter/SelectIcon
enum MSXPopupFilterPrefixSize {
  md24(MSXUIConstants.px_24),
  lg32(MSXUIConstants.px_32);

  const MSXPopupFilterPrefixSize(this.size);

  final double size;
}

/// Selector 分组标题字号，对应 GroupLabel Size
enum MSXPopupFilterGroupTitleSize {
  xs12,
  sm14,
  md16,
  lg18,
}

/// 筛选面板单条配置
class MSXPopupFilterItem {
  const MSXPopupFilterItem({
    required this.id,
    required this.label,
    this.description,
    this.prefixIcon,
    this.prefixSize = MSXPopupFilterPrefixSize.md24,
    this.leading,
    this.selected = false,
    this.enabled = true,
    this.switchValue = false,
    this.areaCode,
    this.hasChildren = false,
    this.showInfo = false,
    this.onTap,
    this.onSwitchChanged,
    this.onInfoTap,
  });

  /// 选项标识，用于选中态和 Key
  final String id;

  /// 16 Regular 主文案
  final String label;

  /// 14 Regular 次级说明，对应 Description
  final String? description;

  /// 左侧 SVG 路径，对应 Prefix Icon
  final String? prefixIcon;

  /// 前缀图标外框，默认 24
  final MSXPopupFilterPrefixSize prefixSize;

  /// 自定义左侧内容，币种 / 国旗优先于 [prefixIcon]
  final Widget? leading;

  /// 初始选中，[MSXPopupFilter.selectedId] 优先
  final bool selected;

  /// 禁用时不响应点击，文字用 textDisable
  final bool enabled;

  /// Switch 行的开关值
  final bool switchValue;

  /// 国家行右侧区号；非空时不再展示勾
  final String? areaCode;

  /// 级联 Current：右侧 16 下箭头
  final bool hasChildren;

  /// 文案旁 16 信息图标
  final bool showInfo;

  final VoidCallback? onTap;

  final ValueChanged<bool>? onSwitchChanged;

  final VoidCallback? onInfoTap;
}

/// Display 段落，可单选
class MSXPopupFilterDisplaySection {
  const MSXPopupFilterDisplaySection({
    required this.title,
    required this.description,
    this.id,
  });

  /// 选中标识，空时用列表下标
  final String? id;

  final String title;
  final String description;
}

/// Selector 分组
class MSXPopupFilterSelectorGroup {
  const MSXPopupFilterSelectorGroup({
    required this.title,
    required this.items,
    this.titleSize = MSXPopupFilterGroupTitleSize.xs12,
    this.columnCount = 2,
  });

  final String title;
  final List<MSXPopupFilterItem> items;
  final MSXPopupFilterGroupTitleSize titleSize;

  /// 每行芯片数，对应 SelectorItem 2/3/4
  final int columnCount;
}

/// 级联一列
class MSXPopupFilterCascadeColumn {
  const MSXPopupFilterCascadeColumn({
    required this.items,
    this.selectedId,
  });

  final List<MSXPopupFilterItem> items;
  final String? selectedId;
}

/// 由 Type / 选中 / 按下 / 禁用推导的行视觉，供渲染与单测共用
class MSXPopupFilterItemVisual {
  const MSXPopupFilterItemVisual({
    required this.background,
    required this.foreground,
    required this.descriptionColor,
    required this.showCheck,
    required this.showEmptyCircle,
    required this.showChevron,
    this.outlinedBorder,
  });

  final Color background;
  final Color foreground;
  final Color descriptionColor;
  final bool showCheck;
  final bool showEmptyCircle;
  final bool showChevron;
  final Color? outlinedBorder;

  static MSXPopupFilterItemVisual resolve({
    required MSXColors colors,
    required MSXPopupFilterType type,
    required bool selected,
    required bool enabled,
    required bool pressed,
    bool showRightArrow = true,
  }) {
    final foreground = enabled ? colors.textFirst : colors.textDisable;
    final descriptionColor = enabled ? colors.textSecond : colors.textDisable;
    final isCountry = type == MSXPopupFilterType.country;
    // 国家选中用 cellClick 底，按下同样是这层底，不用勾
    final background = enabled && (pressed || (selected && isCountry))
        ? colors.cellClick
        : Colors.transparent;

    final isMulti = type == MSXPopupFilterType.multiSelect ||
        type == MSXPopupFilterType.multiCoin;
    final isCheckType = type == MSXPopupFilterType.selected ||
        type == MSXPopupFilterType.coin ||
        isMulti;
    final isJump = type == MSXPopupFilterType.jump;
    final isOutlined = type == MSXPopupFilterType.outlined;

    Color? outlinedBorder;
    if (isOutlined) {
      final emphasized = enabled && (selected || pressed);
      outlinedBorder = emphasized ? colors.borderInput : colors.borderDefault;
    }

    return MSXPopupFilterItemVisual(
      background: background,
      foreground: foreground,
      descriptionColor: descriptionColor,
      showCheck: enabled && selected && isCheckType,
      showEmptyCircle: enabled && !selected && isMulti,
      showChevron: (isJump || (isOutlined && showRightArrow)),
      outlinedBorder: outlinedBorder,
    );
  }
}

/// 设计系统 PopupFilter 筛选面板，还原 Figma MSX PopupFilter
///
/// 默认 Type=Selected。通常作为 [MSXModal] 内容区；弹出用 [showMSXPopupFilter]。
class MSXPopupFilter extends StatefulWidget {
  const MSXPopupFilter({
    super.key,
    this.type = MSXPopupFilterType.selected,
    this.items = const [],
    this.selectedId,
    this.selectedIds,
    this.onSelected,
    this.onSelectedIdsChanged,
    this.showScrollbar = false,
    this.showRightArrow = true,
    this.child,
    this.displays,
    this.selectorGroups,
    this.cascadeColumns,
    this.onCascadeChanged,
    this.maxHeight,
  });

  /// 面板类型，对应 Type
  final MSXPopupFilterType type;

  /// 列表型选项；Selector / Display / Cascading / Slot 可为空
  final List<MSXPopupFilterItem> items;

  /// 单选受控值
  final String? selectedId;

  /// 多选受控值
  final Set<String>? selectedIds;

  final ValueChanged<String>? onSelected;

  final ValueChanged<Set<String>>? onSelectedIdsChanged;

  /// 右侧 3×28 滚动条示意，对应 Show Scrollbar
  final bool showScrollbar;

  /// Outlined 右侧箭头，对应 Right Arrow
  final bool showRightArrow;

  /// Slot 插槽；为空时展示虚线占位
  final Widget? child;

  /// Display 段落列表
  final List<MSXPopupFilterDisplaySection>? displays;

  /// Selector 分组
  final List<MSXPopupFilterSelectorGroup>? selectorGroups;

  /// 级联列，从左到右 Primary / Secondary / Thirty
  final List<MSXPopupFilterCascadeColumn>? cascadeColumns;

  /// 级联每列当前选中 id
  final ValueChanged<List<String?>>? onCascadeChanged;

  /// 超出后滚动，默认不限制
  final double? maxHeight;

  static const panelKey = Key('msx_popup_filter_panel');
  static const scrollBarKey = Key('msx_popup_filter_scrollbar');
  static const slotKey = Key('msx_popup_filter_slot');

  static Key itemKey(String id) => Key('msx_popup_filter_item_$id');

  static Key checkKey(String id) => Key('msx_popup_filter_check_$id');

  static Key circleKey(String id) => Key('msx_popup_filter_circle_$id');

  static Key chevronKey(String id) => Key('msx_popup_filter_chevron_$id');

  static Key switchKey(String id) => Key('msx_popup_filter_switch_$id');

  static const checkIcon = 'assets/images/icon/circle_filled_success.svg';
  static const inactiveCircleIcon = 'assets/images/icon/circle_inactive.svg';
  static const chevronIcon = 'assets/images/icon/chevron_right.svg';
  static const chevronDownIcon = 'assets/images/icon/chevron_down.svg';
  static const infoIcon = 'assets/images/icon/circle_filled_info.svg';

  static const indicatorSize = MSXUIConstants.px_20;
  static const indicatorBox = MSXUIConstants.px_24;
  static const avatarSize = MSXUIConstants.px_28;
  static const chevronSize = MSXUIConstants.px_16;
  static const infoSize = MSXUIConstants.px_16;
  static const primaryColumnWidth = 128.0;

  @override
  State<MSXPopupFilter> createState() => _MSXPopupFilterState();
}

class _MSXPopupFilterState extends State<MSXPopupFilter> {
  late String? _selectedId =
      widget.selectedId ?? _firstSelectedId(widget.items) ?? _firstDisplayId();
  late Set<String> _selectedIds = _initialMultiIds();
  late Map<String, bool> _switchValues = _initialSwitchValues();
  late List<String?> _cascadeIds = widget.cascadeColumns
          ?.map((column) => column.selectedId)
          .toList(growable: true) ??
      <String?>[];

  Set<String> _initialMultiIds() {
    if (widget.selectedIds != null) {
      return {...widget.selectedIds!};
    }
    return {
      for (final item in widget.items)
        if (item.selected) item.id,
    };
  }

  Map<String, bool> _initialSwitchValues() {
    return {
      for (final item in widget.items) item.id: item.switchValue,
    };
  }

  String? _firstDisplayId() {
    final displays = widget.displays;
    if (displays == null || displays.isEmpty) {
      return null;
    }
    return displays.first.id ?? '0';
  }

  String? _firstSelectedId(List<MSXPopupFilterItem> items) {
    for (final item in items) {
      if (item.selected) {
        return item.id;
      }
    }
    return null;
  }

  @override
  void didUpdateWidget(covariant MSXPopupFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedId != oldWidget.selectedId) {
      _selectedId = widget.selectedId ??
          _firstSelectedId(widget.items) ??
          _firstDisplayId();
    }
    if (widget.selectedIds != oldWidget.selectedIds) {
      _selectedIds = widget.selectedIds != null
          ? {...widget.selectedIds!}
          : _initialMultiIds();
    }
    if (widget.items != oldWidget.items) {
      final oldById = {
        for (final item in oldWidget.items) item.id: item,
      };
      for (final item in widget.items) {
        final old = oldById[item.id];
        if (old == null || old.switchValue != item.switchValue) {
          _switchValues[item.id] = item.switchValue;
        }
      }
    }
    if (widget.cascadeColumns != oldWidget.cascadeColumns) {
      _cascadeIds = widget.cascadeColumns
              ?.map((column) => column.selectedId)
              .toList(growable: true) ??
          <String?>[];
    }
  }

  // 弹层里父组件往往不会带着新 selectedId 重建，勾选必须看内部状态
  bool _isSelected(MSXPopupFilterItem item) {
    if (_isMulti) {
      return _selectedIds.contains(item.id);
    }
    return _selectedId == item.id;
  }

  bool _switchValueOf(MSXPopupFilterItem item) {
    return _switchValues[item.id] ?? item.switchValue;
  }

  bool get _isMulti =>
      widget.type == MSXPopupFilterType.multiSelect ||
      widget.type == MSXPopupFilterType.multiCoin;

  bool get _isCheckList =>
      widget.type == MSXPopupFilterType.selected ||
      widget.type == MSXPopupFilterType.coin ||
      widget.type == MSXPopupFilterType.country ||
      _isMulti;

  void _onItemTap(MSXPopupFilterItem item) {
    if (!item.enabled) {
      return;
    }
    if (widget.type == MSXPopupFilterType.filterSwitch) {
      final next = !_switchValueOf(item);
      setState(() => _switchValues[item.id] = next);
      item.onSwitchChanged?.call(next);
      item.onTap?.call();
      return;
    }
    if (_isMulti) {
      final next = {..._selectedIds};
      if (next.contains(item.id)) {
        next.remove(item.id);
      } else {
        next.add(item.id);
      }
      setState(() => _selectedIds = next);
      widget.onSelectedIdsChanged?.call(next);
    } else if (_isCheckList ||
        widget.type == MSXPopupFilterType.selector ||
        widget.type == MSXPopupFilterType.outlined ||
        widget.type == MSXPopupFilterType.display) {
      setState(() => _selectedId = item.id);
      widget.onSelected?.call(item.id);
    } else {
      widget.onSelected?.call(item.id);
    }
    item.onTap?.call();
  }

  void _onCascadeTap(int columnIndex, MSXPopupFilterItem item) {
    if (!item.enabled) {
      return;
    }
    final next = List<String?>.from(_cascadeIds);
    while (next.length <= columnIndex) {
      next.add(null);
    }
    next[columnIndex] = item.id;
    for (var i = columnIndex + 1; i < next.length; i++) {
      next[i] = null;
    }
    setState(() => _cascadeIds = next);
    widget.onCascadeChanged?.call(next);
    item.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    Widget body;
    switch (widget.type) {
      case MSXPopupFilterType.display:
        body = _displayBody();
        break;
      case MSXPopupFilterType.selector:
        body = _selectorBody();
        break;
      case MSXPopupFilterType.cascading:
        body = _cascadeBody();
        break;
      case MSXPopupFilterType.slot:
        body = _slotBody(colors);
        break;
      case MSXPopupFilterType.outlined:
        body = _outlinedBody();
        break;
      default:
        body = _listBody();
        break;
    }

    // 内容超出 [maxHeight] 时内部滚动，滚动条只做设计示意不跟随位移
    Widget content = body;
    if (widget.maxHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight!),
        child: SingleChildScrollView(child: body),
      );
    }

    return ColoredBox(
      key: MSXPopupFilter.panelKey,
      color: colors.layerModel,
      child: Stack(
        children: [
          content,
          if (widget.showScrollbar)
            const Positioned(
              right: MSXUIConstants.spacing8,
              top: 0,
              bottom: 0,
              child: Center(child: _PopupFilterScrollBar()),
            ),
        ],
      ),
    );
  }

  EdgeInsets get _listPadding {
    switch (widget.type) {
      case MSXPopupFilterType.outlined:
        return const EdgeInsets.only(
          top: MSXUIConstants.spacing8,
          bottom: MSXUIConstants.spacing24,
        );
      case MSXPopupFilterType.slot:
        return const EdgeInsets.only(
          top: MSXUIConstants.spacing16,
          bottom: MSXUIConstants.spacing8,
        );
      case MSXPopupFilterType.selector:
      case MSXPopupFilterType.display:
      case MSXPopupFilterType.cascading:
        return EdgeInsets.zero;
      default:
        return const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing8);
    }
  }

  Widget _listBody() {
    return Padding(
      padding: _listPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in widget.items)
            _PopupFilterRow(
              item: item,
              type: widget.type,
              selected: _isSelected(item),
              switchValue: _switchValueOf(item),
              showRightArrow: widget.showRightArrow,
              onTap: () => _onItemTap(item),
            ),
        ],
      ),
    );
  }

  Widget _outlinedBody() {
    return Padding(
      padding: _listPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.items.length; i++) ...[
            if (i > 0) const SizedBox(height: MSXUIConstants.spacing12),
            _PopupFilterRow(
              item: widget.items[i],
              type: widget.type,
              selected: _isSelected(widget.items[i]),
              switchValue: _switchValueOf(widget.items[i]),
              showRightArrow: widget.showRightArrow,
              onTap: () => _onItemTap(widget.items[i]),
            ),
          ],
        ],
      ),
    );
  }

  /// Display：标题 16 Medium + 段落 14 Regular，选中右侧 20 勾
  Widget _displayBody() {
    final sections = widget.displays ?? const <MSXPopupFilterDisplaySection>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: MSXUIConstants.spacing24),
          _DisplaySectionRow(
            section: sections[i],
            id: sections[i].id ?? '$i',
            selected: _selectedId == (sections[i].id ?? '$i'),
            onTap: () {
              final id = sections[i].id ?? '$i';
              _onItemTap(MSXPopupFilterItem(id: id, label: sections[i].title));
            },
          ),
        ],
      ],
    );
  }

  Widget _selectorBody() {
    final groups =
        widget.selectorGroups ?? const <MSXPopupFilterSelectorGroup>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: MSXUIConstants.spacing8),
          _SelectorGroupView(
            group: groups[i],
            selectedId: _selectedId,
            onSelected: (item) => _onItemTap(item),
          ),
        ],
      ],
    );
  }

  Widget _cascadeBody() {
    final columns =
        widget.cascadeColumns ?? const <MSXPopupFilterCascadeColumn>[];
    if (columns.isEmpty) {
      return const SizedBox.shrink();
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < columns.length; i++)
            _CascadeColumnView(
              column: columns[i],
              columnIndex: i,
              selectedId: i < _cascadeIds.length
                  ? _cascadeIds[i]
                  : columns[i].selectedId,
              onSelected: (item) => _onCascadeTap(i, item),
            ),
        ],
      ),
    );
  }

  Widget _slotBody(MSXColors colors) {
    return Padding(
      padding: _listPadding,
      child: SizedBox(
        key: MSXPopupFilter.slotKey,
        height: 214,
        width: double.infinity,
        child: widget.child ??
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
                border: Border.all(
                  color: colors.textBrand,
                  width: MSXUIConstants.px_1,
                ),
              ),
            ),
      ),
    );
  }
}

/// Display 段落行：标题 + 说明，选中时右侧 20 勾
class _DisplaySectionRow extends StatefulWidget {
  const _DisplaySectionRow({
    required this.section,
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final MSXPopupFilterDisplaySection section;
  final String id;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_DisplaySectionRow> createState() => _DisplaySectionRowState();
}

class _DisplaySectionRowState extends State<_DisplaySectionRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      key: MSXPopupFilter.itemKey(widget.id),
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: ColoredBox(
        color: _pressed ? colors.cellClick : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.spacing16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.section.title,
                      style: colors.textFirst.s16W500.copyWith(height: 1.3),
                    ),
                  ),
                  if (widget.selected)
                    Padding(
                      padding: const EdgeInsets.all(MSXUIConstants.spacing2),
                      child: SvgPicture.asset(
                        MSXPopupFilter.checkIcon,
                        key: MSXPopupFilter.checkKey(widget.id),
                        width: MSXPopupFilter.indicatorSize,
                        height: MSXPopupFilter.indicatorSize,
                        colorFilter: ColorFilter.mode(
                          colors.textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    )
                  else
                    const SizedBox(
                      width: MSXPopupFilter.indicatorBox,
                      height: MSXPopupFilter.indicatorBox,
                    ),
                ],
              ),
              const SizedBox(height: MSXUIConstants.spacing8),
              Text(
                widget.section.description,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 列表行：整行热区，按下 cellClick；Outlined 额外画 8 圆角描边
class _PopupFilterRow extends StatefulWidget {
  const _PopupFilterRow({
    required this.item,
    required this.type,
    required this.selected,
    required this.switchValue,
    required this.showRightArrow,
    required this.onTap,
  });

  final MSXPopupFilterItem item;
  final MSXPopupFilterType type;
  final bool selected;
  final bool switchValue;
  final bool showRightArrow;
  final VoidCallback onTap;

  @override
  State<_PopupFilterRow> createState() => _PopupFilterRowState();
}

class _PopupFilterRowState extends State<_PopupFilterRow> {
  bool _pressed = false;

  bool get _canTap =>
      widget.item.enabled && widget.type != MSXPopupFilterType.display;

  void _setPressed(bool value) {
    if (_pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXPopupFilterItemVisual.resolve(
      colors: colors,
      type: widget.type,
      selected: widget.selected,
      enabled: widget.item.enabled,
      pressed: _pressed,
      showRightArrow: widget.showRightArrow,
    );

    final row = widget.type == MSXPopupFilterType.outlined
        ? _outlined(colors, visual)
        : _plain(visual);

    return GestureDetector(
      key: MSXPopupFilter.itemKey(widget.item.id),
      behavior: HitTestBehavior.opaque,
      onTapDown: _canTap ? (_) => _setPressed(true) : null,
      onTapUp: _canTap ? (_) => _setPressed(false) : null,
      onTapCancel: _canTap ? () => _setPressed(false) : null,
      onTap: _canTap ? widget.onTap : null,
      child: row,
    );
  }

  /// 默认列表行。单行选项固定 56，左右 16，文案和右侧控件间距 12，内容垂直居中。
  /// 带说明或前缀图标时仍用四周 16 的内边距，避免把说明裁掉。
  Widget _plain(MSXPopupFilterItemVisual visual) {
    final compact = (widget.item.description == null ||
            widget.item.description!.isEmpty) &&
        widget.item.leading == null &&
        (widget.item.prefixIcon == null || widget.item.prefixIcon!.isEmpty);
    final row = Row(
      children: [
        Expanded(child: _prefix(visual)),
        const SizedBox(width: MSXUIConstants.spacing12),
        _trailing(visual),
      ],
    );
    if (!compact) {
      return ColoredBox(
        color: visual.background,
        child: Padding(
          padding: const EdgeInsets.all(MSXUIConstants.spacing16),
          child: row,
        ),
      );
    }
    return ColoredBox(
      color: visual.background,
      child: SizedBox(
        height: MSXUIConstants.px_56,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.spacing16,
          ),
          child: row,
        ),
      ),
    );
  }

  /// Outlined：外层左右 16，内层 8 圆角描边
  Widget _outlined(MSXColors colors, MSXPopupFilterItemVisual visual) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
          border: Border.all(
            color: visual.outlinedBorder ?? colors.borderDefault,
            width: MSXUIConstants.px_1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(MSXUIConstants.spacing16),
          child: Row(
            children: [
              Expanded(child: _prefix(visual)),
              if (visual.showChevron) _chevron(visual.foreground),
            ],
          ),
        ),
      ),
    );
  }

  /// 左侧：28 币种/国旗或 24 前缀图标 + 文案
  Widget _prefix(MSXPopupFilterItemVisual visual) {
    final leading = _leading(visual);
    return Row(
      children: [
        if (leading != null) ...[
          leading,
          const SizedBox(width: MSXUIConstants.spacing12),
        ],
        Expanded(child: _labelBlock(visual)),
      ],
    );
  }

  Widget? _leading(MSXPopupFilterItemVisual visual) {
    if (widget.item.leading != null) {
      return widget.item.leading;
    }
    final icon = widget.item.prefixIcon;
    if (icon == null || icon.isEmpty) {
      return null;
    }
    final size = widget.item.prefixSize.size;
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(
        icon,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(visual.foreground, BlendMode.srcIn),
      ),
    );
  }

  /// 主文案 16 Regular，说明 14 Regular 且与标题间距 2
  Widget _labelBlock(MSXPopupFilterItemVisual visual) {
    final description = widget.item.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                widget.item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: visual.foreground.s16W400.copyWith(height: 1.3),
              ),
            ),
            if (widget.item.showInfo) ...[
              const SizedBox(width: MSXUIConstants.spacing4),
              GestureDetector(
                onTap: widget.item.onInfoTap,
                child: SvgPicture.asset(
                  MSXPopupFilter.infoIcon,
                  width: MSXPopupFilter.infoSize,
                  height: MSXPopupFilter.infoSize,
                  colorFilter: ColorFilter.mode(
                    visual.foreground,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: MSXUIConstants.spacing2),
          Text(
            description,
            style: visual.descriptionColor.s14W400.copyWith(height: 1.3),
          ),
        ],
      ],
    );
  }

  /// 右侧控件：开关 / 区号 / 选中勾 / 空心圆 / 箭头 / 24 占位
  Widget _trailing(MSXPopupFilterItemVisual visual) {
    if (widget.type == MSXPopupFilterType.filterSwitch) {
      return IgnorePointer(
        child: KeyedSubtree(
          key: MSXPopupFilter.switchKey(widget.item.id),
          child: MSXJCSwitch(
            value: widget.switchValue,
            enabled: widget.item.enabled,
            size: MSXSwitchSize.s24,
            onToggle: (_) {},
          ),
        ),
      );
    }

    final areaCode = widget.item.areaCode;
    if (areaCode != null && areaCode.isNotEmpty) {
      return Text(
        areaCode,
        style: visual.foreground.s16W400.copyWith(height: 1.3),
      );
    }

    if (visual.showCheck) {
      return Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing2),
        child: SvgPicture.asset(
          MSXPopupFilter.checkIcon,
          key: MSXPopupFilter.checkKey(widget.item.id),
          width: MSXPopupFilter.indicatorSize,
          height: MSXPopupFilter.indicatorSize,
          colorFilter: ColorFilter.mode(visual.foreground, BlendMode.srcIn),
        ),
      );
    }
    if (visual.showEmptyCircle) {
      return Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing2),
        child: SvgPicture.asset(
          MSXPopupFilter.inactiveCircleIcon,
          key: MSXPopupFilter.circleKey(widget.item.id),
          width: MSXPopupFilter.indicatorSize,
          height: MSXPopupFilter.indicatorSize,
          colorFilter: ColorFilter.mode(visual.foreground, BlendMode.srcIn),
        ),
      );
    }
    if (visual.showChevron) {
      return _chevron(visual.foreground);
    }
    if (widget.type == MSXPopupFilterType.selected ||
        widget.type == MSXPopupFilterType.coin ||
        widget.type == MSXPopupFilterType.country) {
      return const SizedBox(
        width: MSXPopupFilter.indicatorBox,
        height: MSXPopupFilter.indicatorBox,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _chevron(Color color) {
    return SvgPicture.asset(
      MSXPopupFilter.chevronIcon,
      key: MSXPopupFilter.chevronKey(widget.item.id),
      width: MSXPopupFilter.chevronSize,
      height: MSXPopupFilter.chevronSize,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Selector 分组：标题 + 2/3/4 列芯片，复用 [MSXSelector]
class _SelectorGroupView extends StatelessWidget {
  const _SelectorGroupView({
    required this.group,
    required this.selectedId,
    required this.onSelected,
  });

  final MSXPopupFilterSelectorGroup group;
  final String? selectedId;
  final ValueChanged<MSXPopupFilterItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final columns = group.columnCount.clamp(2, 4);
    final rows = <List<MSXPopupFilterItem>>[];
    for (var i = 0; i < group.items.length; i += columns) {
      rows.add(
        group.items.sublist(
          i,
          i + columns > group.items.length ? group.items.length : i + columns,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing8,
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing4,
            ),
            child: Text(group.title, style: _titleStyle(colors)),
          ),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.spacing16,
                vertical: MSXUIConstants.spacing4,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < columns; i++) ...[
                    if (i > 0) const SizedBox(width: MSXUIConstants.spacing8),
                    Expanded(
                      child: i < row.length
                          ? MSXSelector(
                              key: MSXPopupFilter.itemKey(row[i].id),
                              label: row[i].label,
                              selected:
                                  selectedId == row[i].id || row[i].selected,
                              enabled: row[i].enabled,
                              showCheck: false,
                              style: MSXSelectorStyle.fill,
                              size: MSXSelectorSize.s32,
                              width: double.infinity,
                              onTap: () => onSelected(row[i]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  TextStyle _titleStyle(MSXColors colors) {
    switch (group.titleSize) {
      case MSXPopupFilterGroupTitleSize.xs12:
        return colors.textSecond.s12W400.copyWith(height: 1.3);
      case MSXPopupFilterGroupTitleSize.sm14:
        return colors.textFirst.s14W500.copyWith(height: 1.3);
      case MSXPopupFilterGroupTitleSize.md16:
        return colors.textFirst.s16W500.copyWith(height: 1.3);
      case MSXPopupFilterGroupTitleSize.lg18:
        return colors.textFirst.s18W500.copyWith(height: 1.3);
    }
  }
}

/// 级联列：Primary 固定 128，其余均分；Active 14 Medium，Inactive 14 Regular
class _CascadeColumnView extends StatelessWidget {
  const _CascadeColumnView({
    required this.column,
    required this.columnIndex,
    required this.selectedId,
    required this.onSelected,
  });

  final MSXPopupFilterCascadeColumn column;
  final int columnIndex;
  final String? selectedId;
  final ValueChanged<MSXPopupFilterItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final isPrimary = columnIndex == 0;
    final child = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in column.items)
          _CascadeItem(
            item: item,
            selected: selectedId == item.id || item.selected,
            isPrimary: isPrimary,
            onTap: () => onSelected(item),
          ),
      ],
    );

    if (isPrimary) {
      return SizedBox(
        width: MSXPopupFilter.primaryColumnWidth,
        child: child,
      );
    }
    return Expanded(child: child);
  }
}

class _CascadeItem extends StatefulWidget {
  const _CascadeItem({
    required this.item,
    required this.selected,
    required this.isPrimary,
    required this.onTap,
  });

  final MSXPopupFilterItem item;
  final bool selected;
  final bool isPrimary;
  final VoidCallback onTap;

  @override
  State<_CascadeItem> createState() => _CascadeItemState();
}

class _CascadeItemState extends State<_CascadeItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final enabled = widget.item.enabled;
    final selected = widget.selected;
    final color = !enabled
        ? colors.textDisable
        : selected
            ? colors.textFirst
            : colors.textSecond;
    final style = selected
        ? color.s14W500.copyWith(height: 1.3)
        : color.s14W400.copyWith(height: 1.3);

    return GestureDetector(
      key: MSXPopupFilter.itemKey(widget.item.id),
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onTap : null,
      child: ColoredBox(
        color: enabled && _pressed ? colors.cellClick : Colors.transparent,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            MSXUIConstants.spacing16,
            MSXUIConstants.spacing16,
            widget.isPrimary
                ? MSXUIConstants.spacing12
                : MSXUIConstants.spacing16,
            MSXUIConstants.spacing16,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              if (widget.item.hasChildren)
                SvgPicture.asset(
                  MSXPopupFilter.chevronDownIcon,
                  width: MSXPopupFilter.chevronSize,
                  height: MSXPopupFilter.chevronSize,
                  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupFilterScrollBar extends StatelessWidget {
  const _PopupFilterScrollBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: MSXPopupFilter.scrollBarKey,
      width: MSXUIConstants.px_3,
      height: MSXUIConstants.px_28,
      decoration: BoxDecoration(
        color: context.cvColors().borderDefault,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
      ),
    );
  }
}

/// 弹出筛选面板：包在设计系统 Modal 内，默认无页脚
Future<void> showMSXPopupFilter(
  BuildContext context, {
  String? title,
  MSXPopupFilterType type = MSXPopupFilterType.selected,
  List<MSXPopupFilterItem> items = const [],
  String? selectedId,
  Set<String>? selectedIds,
  ValueChanged<String>? onSelected,
  ValueChanged<Set<String>>? onSelectedIdsChanged,
  bool showScrollbar = false,
  bool showRightArrow = true,
  Widget? child,
  List<MSXPopupFilterDisplaySection>? displays,
  List<MSXPopupFilterSelectorGroup>? selectorGroups,
  List<MSXPopupFilterCascadeColumn>? cascadeColumns,
  ValueChanged<List<String?>>? onCascadeChanged,
  bool showFooter = false,
  bool showClose = true,
  String? confirmText,
  VoidCallback? onConfirm,
  VoidCallback? onClose,
}) {
  return showMSXModal(
    context,
    title: title,
    showFooter: showFooter,
    showClose: showClose,
    // 单选列表自己有上下 8。再套弹层默认的上 16，标题和第一项会空出一截。
    bodyPadding: type == MSXPopupFilterType.selected ? EdgeInsets.zero : null,
    confirmText: confirmText,
    onConfirm: onConfirm,
    onClose: onClose,
    child: MSXPopupFilter(
      type: type,
      items: items,
      selectedId: selectedId,
      selectedIds: selectedIds,
      onSelected: onSelected,
      onSelectedIdsChanged: onSelectedIdsChanged,
      showScrollbar: showScrollbar,
      showRightArrow: showRightArrow,
      displays: displays,
      selectorGroups: selectorGroups,
      cascadeColumns: cascadeColumns,
      onCascadeChanged: onCascadeChanged,
      child: child,
    ),
  );
}
