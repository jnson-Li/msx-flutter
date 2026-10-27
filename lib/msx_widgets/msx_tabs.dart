import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// Tabs 字号，对应设计稿 Font Size
enum MSXTabsSize {
  /// 24 Semibold，栏高 56，一级标题
  size24,

  /// 18 Semibold，栏高 44，导航栏默认
  size18,

  /// 16 Medium，栏高 44，默认带下划线
  size16,

  /// 14 Medium，栏高 40
  size14,

  /// 12 Regular，28 高胶囊
  size12,
}

/// 右侧附加区，对应设计稿 Suffix Icon
enum MSXTabsSuffix {
  /// 无右侧图标
  none,

  /// 一个筛选图标
  icon,

  /// 筛选 + 设置
  twoIcons,

  /// 分割线 + More + 下拉
  more,
}

/// 单条 Tab 的装饰，对应设计稿 Variable
class MSXTabItem {
  const MSXTabItem({
    required this.text,
    this.dropdown = false,
    this.tag = false,
    this.tagText,
    this.hot = false,
    this.badge = false,
  });

  final String text;

  /// 标题旁展开箭头，选中朝上
  final bool dropdown;

  /// 标题旁品牌 Tag
  final bool tag;

  /// Tag 文案，空则用 Tag
  final String? tagText;

  /// 标题旁 Hot 图标
  final bool hot;

  /// 标题右上角 6 红点
  final bool badge;
}

/// 由字号推导出的尺寸，供渲染与单测共用
class MSXTabsVisual {
  const MSXTabsVisual({
    required this.barHeight,
    required this.itemHeight,
    required this.fontSize,
    required this.fontWeight,
    required this.gap,
    required this.suffixIconSize,
    required this.capsule,
    required this.defaultShowLine,
    required this.defaultShowDivider,
  });

  final double barHeight;
  final double itemHeight;
  final double fontSize;
  final FontWeight fontWeight;
  final double gap;
  final double suffixIconSize;
  final bool capsule;
  final bool defaultShowLine;
  final bool defaultShowDivider;

  static MSXTabsVisual resolve(MSXTabsSize size) {
    switch (size) {
      case MSXTabsSize.size24:
        return const MSXTabsVisual(
          barHeight: MSXUIConstants.px_56,
          itemHeight: MSXUIConstants.px_56,
          fontSize: MSXUIConstants.textSize24,
          fontWeight: FontWeight.w700,
          gap: MSXUIConstants.spacing20,
          suffixIconSize: MSXUIConstants.px_20,
          capsule: false,
          defaultShowLine: false,
          defaultShowDivider: true,
        );
      case MSXTabsSize.size18:
        return const MSXTabsVisual(
          barHeight: MSXUIConstants.px_44,
          itemHeight: MSXUIConstants.px_44,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          gap: MSXUIConstants.spacing20,
          suffixIconSize: MSXUIConstants.px_16,
          capsule: false,
          defaultShowLine: false,
          defaultShowDivider: true,
        );
      case MSXTabsSize.size16:
        return const MSXTabsVisual(
          barHeight: MSXUIConstants.px_44,
          itemHeight: MSXUIConstants.px_44,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          gap: MSXUIConstants.spacing16,
          suffixIconSize: MSXUIConstants.px_16,
          capsule: false,
          defaultShowLine: true,
          defaultShowDivider: true,
        );
      case MSXTabsSize.size14:
        return const MSXTabsVisual(
          barHeight: MSXUIConstants.px_40,
          itemHeight: MSXUIConstants.px_40,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          gap: MSXUIConstants.spacing16,
          suffixIconSize: MSXUIConstants.px_20,
          capsule: false,
          defaultShowLine: false,
          defaultShowDivider: true,
        );
      case MSXTabsSize.size12:
        return const MSXTabsVisual(
          barHeight: MSXUIConstants.px_44,
          itemHeight: MSXUIConstants.px_28,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          gap: MSXUIConstants.spacing16,
          suffixIconSize: MSXUIConstants.px_20,
          capsule: true,
          defaultShowLine: false,
          defaultShowDivider: false,
        );
    }
  }

  TextStyle labelStyle(Color color) {
    return TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.3,
      fontFamily: 'Switzer',
      fontFamilyFallback: const ['PingFang SC', 'Roboto'],
    );
  }
}

/// 设计系统 Tabs 标签栏，还原 Figma MSX Tabs
///
/// 默认 Font Size=18、无下划线、有底部分割、无 Suffix。
/// 选中用主色，未选中用三级色；12 号选中为胶囊底。
class MSXTabs extends StatelessWidget {
  const MSXTabs({
    super.key,
    required this.items,
    this.size = MSXTabsSize.size18,
    this.selectedIndex = 0,
    this.showLine,
    this.showDivider,
    this.suffix = MSXTabsSuffix.none,
    this.moreText,
    this.onChanged,
    this.onDropdown,
    this.onSuffix,
    this.onSuffixSecond,
    this.onMore,
  });

  final List<MSXTabItem> items;
  final MSXTabsSize size;
  final int selectedIndex;

  /// 选中项下划线 16×3；空则 16 号默认开，其余默认关
  final bool? showLine;

  /// 底部分割；空则 12 号默认关，其余默认开
  final bool? showDivider;

  final MSXTabsSuffix suffix;
  final String? moreText;
  final ValueChanged<int>? onChanged;
  final ValueChanged<int>? onDropdown;
  final VoidCallback? onSuffix;
  final VoidCallback? onSuffixSecond;
  final VoidCallback? onMore;

  static const itemKeyPrefix = 'msx_tabs_item_';
  static const labelKeyPrefix = 'msx_tabs_label_';
  static const dividerKey = Key('msx_tabs_divider');
  static const tagKey = Key('msx_tabs_tag');
  static const hotKey = Key('msx_tabs_hot');
  static const badgeKey = Key('msx_tabs_badge');
  static const capsuleKeyPrefix = 'msx_tabs_capsule_';
  static const dropdownKey = Key('msx_tabs_dropdown');
  static const suffixKey = Key('msx_tabs_suffix');
  static const moreKey = Key('msx_tabs_more');

  static Key itemKey(int index) => Key('$itemKeyPrefix$index');

  static Key labelKey(int index) => Key('$labelKeyPrefix$index');

  static Key capsuleKey(int index) => Key('$capsuleKeyPrefix$index');

  static const expandIcon = 'assets/images/icon/expand.svg';
  static const collapseIcon = 'assets/images/icon/collapse.svg';
  static const filterIcon = 'assets/images/icon/filter.svg';
  static const settingsIcon = 'assets/images/icon/settings_alt_2.svg';
  static const hotIcon = 'assets/images/icon/hot.svg';
  static const defaultTag = 'Tag';
  static const defaultMore = 'More';
  static const underlineWidth = 16.0;
  static const underlineHeight = 3.0;
  static const dropdownIconSize = 16.0;
  static const hotIconSize = 20.0;
  static const badgeSize = 6.0;

  static Key lineItemKey(int index) => Key('msx_tabs_line_$index');

  MSXTabsVisual get visual => MSXTabsVisual.resolve(size);

  bool get _showLine => showLine ?? visual.defaultShowLine;

  bool get _showDivider => showDivider ?? visual.defaultShowDivider;

  int get _selected {
    if (items.isEmpty) {
      return -1;
    }
    if (selectedIndex < 0) {
      return -1;
    }
    if (selectedIndex >= items.length) {
      return items.length - 1;
    }
    return selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: visual.barHeight,
          width: double.infinity,
          child: Row(
            children: [
              Expanded(child: _tabRow(context, colors)),
              if (suffix != MSXTabsSuffix.none) _suffix(context, colors),
            ],
          ),
        ),
        if (_showDivider)
          const MSXCommonDividerLine(
            key: dividerKey,
            lineHeight: MSXUIConstants.px_0_5,
          ),
      ],
    );
  }

  /// 左侧 Tab 列表：左内边距 16，项间距随字号 20/16，超出横向滚动
  Widget _tabRow(BuildContext context, MSXColors colors) {
    return Padding(
      padding: const EdgeInsets.only(left: MSXUIConstants.spacing16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        separatorBuilder: (_, __) => SizedBox(width: visual.gap),
        itemBuilder: (context, index) {
          return _tabItem(context, colors, items[index], index);
        },
      ),
    );
  }

  Widget _tabItem(
    BuildContext context,
    MSXColors colors,
    MSXTabItem item,
    int index,
  ) {
    final selected = index == _selected;
    final labelColor = selected ? colors.textFirst : colors.textThird;
    final showItemLine = _showLine && selected && !visual.capsule;
    return GestureDetector(
      key: itemKey(index),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (index != _selected) {
          onChanged?.call(index);
        }
        if (item.dropdown) {
          onDropdown?.call(index);
        }
      },
      child: SizedBox(
        height: visual.barHeight,
        child: visual.capsule
            ? Align(
                alignment: Alignment.centerLeft,
                child: _capsuleLabel(colors, item, index, selected, labelColor),
              )
            : _textItem(
                colors, item, index, selected, labelColor, showItemLine),
      ),
    );
  }

  /// 12 号胶囊：高 28、左右 10、圆角 999，选中铺 container
  Widget _capsuleLabel(
    MSXColors colors,
    MSXTabItem item,
    int index,
    bool selected,
    Color labelColor,
  ) {
    return Container(
      key: capsuleKey(index),
      height: visual.itemHeight,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? colors.container : Colors.transparent,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.text,
            key: labelKey(index),
            style: visual.labelStyle(labelColor),
          ),
          if (item.dropdown) _dropdownIcon(colors, selected),
          if (item.tag) _tag(item),
          if (item.hot) _hotIcon(),
          if (item.badge) _badge(colors),
        ],
      ),
    );
  }

  /// 18/16/14/24：标题列 + 可选下划线，装饰贴在右侧
  Widget _textItem(
    MSXColors colors,
    MSXTabItem item,
    int index,
    bool selected,
    Color labelColor,
    bool showItemLine,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: showItemLine ? underlineHeight : 0,
                ),
                child: Center(
                  child: Text(
                    item.text,
                    key: labelKey(index),
                    style: visual.labelStyle(labelColor),
                  ),
                ),
              ),
            ),
            if (showItemLine)
              Container(
                key: lineItemKey(index),
                width: underlineWidth,
                height: underlineHeight,
                color: colors.textFirst,
              ),
          ],
        ),
        if (item.dropdown || item.tag || item.hot || item.badge)
          const SizedBox(width: MSXUIConstants.spacing4),
        if (item.dropdown) _dropdownIcon(colors, selected),
        if (item.tag) _tag(item),
        if (item.hot) _hotIcon(),
        if (item.badge) _badge(colors),
      ],
    );
  }

  Widget _dropdownIcon(MSXColors colors, bool selected) {
    return SvgPicture.asset(
      selected ? expandIcon : collapseIcon,
      key: dropdownKey,
      width: dropdownIconSize,
      height: dropdownIconSize,
      colorFilter: ColorFilter.mode(
        selected ? colors.textFirst : colors.textThird,
        BlendMode.srcIn,
      ),
    );
  }

  Widget _tag(MSXTabItem item) {
    return Container(
      key: tagKey,
      height: MSXUIConstants.px_20,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: MSXJCBaseColor.primary2,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
      ),
      child: Text(
        item.tagText ?? defaultTag,
        style: MSXJCBaseColor.primary6.s10W500.copyWith(height: 1.3),
      ),
    );
  }

  Widget _hotIcon() {
    return SvgPicture.asset(
      hotIcon,
      key: hotKey,
      width: hotIconSize,
      height: hotIconSize,
    );
  }

  Widget _badge(MSXColors colors) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        key: badgeKey,
        width: badgeSize,
        height: badgeSize,
        decoration: BoxDecoration(
          color: colors.hot,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  /// 右侧 Suffix：1 图标 / 2 图标 / More，高度与栏对齐
  Widget _suffix(BuildContext context, MSXColors colors) {
    final iconSize = visual.suffixIconSize;
    return Container(
      key: suffixKey,
      height: visual.barHeight,
      color: colors.bgFirst,
      padding: const EdgeInsets.only(
        left: MSXUIConstants.spacing8,
        right: MSXUIConstants.spacing16,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (suffix == MSXTabsSuffix.more) ...[
            Container(
              width: 1,
              height: MSXUIConstants.px_16,
              color: colors.borderSubtle,
            ),
            const SizedBox(width: MSXUIConstants.spacing8),
            GestureDetector(
              key: moreKey,
              onTap: onMore,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    moreText ?? defaultMore,
                    style: (visual.barHeight <= MSXUIConstants.px_40
                            ? colors.textFirst.s14W500
                            : colors.textFirst.s16W500)
                        .copyWith(height: 1.3),
                  ),
                  const SizedBox(width: 2),
                  SvgPicture.asset(
                    collapseIcon,
                    width: iconSize,
                    height: iconSize,
                    colorFilter: ColorFilter.mode(
                      colors.textFirst,
                      BlendMode.srcIn,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            _suffixIcon(
              asset: filterIcon,
              size: iconSize,
              color: colors.textFirst,
              onTap: onSuffix,
            ),
            if (suffix == MSXTabsSuffix.twoIcons) ...[
              const SizedBox(width: MSXUIConstants.spacing12),
              _suffixIcon(
                asset: settingsIcon,
                size: iconSize,
                color: colors.textFirst,
                onTap: onSuffixSecond,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _suffixIcon({
    required String asset,
    required double size,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing4),
        child: SvgPicture.asset(
          asset,
          width: size,
          height: size,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      ),
    );
  }
}
