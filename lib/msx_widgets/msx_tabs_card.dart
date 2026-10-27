import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// TabsCard 高度，对应设计稿 Size
enum MSXTabsCardSize {
  /// 栏高 40
  s40,

  /// 栏高 36
  s36,

  /// 栏高 32，默认
  s32,

  /// 栏高 28
  s28,

  /// 栏高 24，仅图标项
  s24,
}

/// TabsCard 宽度策略，对应设计稿 Layout
enum MSXTabsCardLayout {
  /// 按内容固定宽度：2 项 140，3 项 208
  fixed,

  /// 拉满父级宽度，选项均分
  fill,
}

/// TabsCard 着色，对应普通选项卡与买卖切换
enum MSXTabsCardStyle {
  /// 选中白底主色字
  standard,

  /// 买绿 / 卖红，选中反白字
  buySell,
}

/// 单个选项，文字或图标
class MSXTabsCardItem {
  const MSXTabsCardItem({
    this.text,
    this.icon,
  });

  /// 14 Medium 文案；空则用 Tabs
  final String? text;

  /// 24 号图标路径；空则按序号用默认图
  final String? icon;
}

/// 由 Size / Corner 推导出的尺寸，供渲染与单测共用
class MSXTabsCardVisual {
  const MSXTabsCardVisual({
    required this.height,
    required this.trackRadius,
    required this.itemRadius,
    required this.itemPadding,
    required this.iconOnly,
  });

  final double height;
  final double trackRadius;
  final double itemRadius;
  final double itemPadding;
  final bool iconOnly;

  static const trackPadding = 2.0;
  static const pillRadius = 48.0;
  static const iconSize = MSXUIConstants.px_14;
  static const iconItemSize = MSXUIConstants.px_20;
  static const iconGap = MSXUIConstants.spacing4;

  /// 按设计稿把栏高、圆角和内边距落到具体像素
  static MSXTabsCardVisual resolve({
    required MSXTabsCardSize size,
    required bool rounded,
  }) {
    late final double height;
    switch (size) {
      case MSXTabsCardSize.s40:
        height = MSXUIConstants.px_40;
        break;
      case MSXTabsCardSize.s36:
        height = MSXUIConstants.px_36;
        break;
      case MSXTabsCardSize.s32:
        height = MSXUIConstants.px_32;
        break;
      case MSXTabsCardSize.s28:
        height = MSXUIConstants.px_28;
        break;
      case MSXTabsCardSize.s24:
        height = MSXUIConstants.px_24;
        break;
    }
    final iconOnly = size == MSXTabsCardSize.s24;
    return MSXTabsCardVisual(
      height: height,
      trackRadius: rounded ? pillRadius : MSXUIConstants.radius6,
      itemRadius: rounded ? pillRadius : MSXUIConstants.radius4,
      itemPadding: iconOnly ? 0 : MSXUIConstants.spacing16,
      iconOnly: iconOnly,
    );
  }

  /// Fixed：2 项 140、3 项每格 68；图标态按 20 项宽 + 4 间距
  double? fixedWidth(int count) {
    if (iconOnly) {
      if (count <= 0) {
        return trackPadding * 2;
      }
      return iconItemSize * count + iconGap * (count - 1) + trackPadding * 2;
    }
    if (count <= 2) {
      return MSXUIConstants.px_140;
    }
    return MSXUIConstants.px_68 * count + trackPadding * 2;
  }
}

/// 设计系统 TabsCard 选项卡，还原 Figma MSX TabsCard
///
/// 默认 Size=32、Layout=Fixed、Corner=False、Style=Standard。
/// 轨道铺 container，选中项铺白底；买卖态用 tradeBuy / tradeSell。
class MSXTabsCard extends StatelessWidget {
  const MSXTabsCard({
    super.key,
    required this.items,
    this.size = MSXTabsCardSize.s32,
    this.layout = MSXTabsCardLayout.fixed,
    this.rounded = false,
    this.style = MSXTabsCardStyle.standard,
    this.selectedIndex = 0,
    this.width,
    this.onChanged,
  });

  final List<MSXTabsCardItem> items;
  final MSXTabsCardSize size;
  final MSXTabsCardLayout layout;
  final bool rounded;
  final MSXTabsCardStyle style;
  final int selectedIndex;
  final double? width;
  final ValueChanged<int>? onChanged;

  static const itemKeyPrefix = 'msx_tabs_card_item_';
  static const labelKeyPrefix = 'msx_tabs_card_label_';
  static const iconKeyPrefix = 'msx_tabs_card_icon_';
  static const trackKey = Key('msx_tabs_card_track');

  static const growthChartIcon = 'assets/images/icon/growth_chart.svg';
  static const chartPieIcon = 'assets/images/icon/chart_pie.svg';
  static const defaultText = 'Tabs';

  static Key itemKey(int index) => Key('$itemKeyPrefix$index');

  static Key labelKey(int index) => Key('$labelKeyPrefix$index');

  static Key iconKey(int index) => Key('$iconKeyPrefix$index');

  MSXTabsCardVisual get visual =>
      MSXTabsCardVisual.resolve(size: size, rounded: rounded);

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

  String _iconOf(MSXTabsCardItem item, int index) {
    if (item.icon != null && item.icon!.isNotEmpty) {
      return item.icon!;
    }
    return index == 0 ? growthChartIcon : chartPieIcon;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final count = items.length;
    // Fill 拉满父级；Fixed / 图标态按设计宽，避免被 stretch 父级撑开
    final trackWidth = width ??
        (layout == MSXTabsCardLayout.fill && !visual.iconOnly
            ? double.infinity
            : visual.fixedWidth(count));
    final track = Container(
      key: trackKey,
      height: visual.height,
      width: trackWidth,
      padding: const EdgeInsets.all(MSXTabsCardVisual.trackPadding),
      decoration: BoxDecoration(
        color: colors.container,
        borderRadius: BorderRadius.circular(visual.trackRadius),
      ),
      child: Row(
        mainAxisSize:
            trackWidth == double.infinity ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (var index = 0; index < count; index++) ...[
            if (visual.iconOnly && index > 0)
              const SizedBox(width: MSXTabsCardVisual.iconGap),
            _itemSlot(colors, items[index], index, count),
          ],
        ],
      ),
    );
    if (trackWidth == double.infinity) {
      return track;
    }
    return Align(alignment: Alignment.centerLeft, child: track);
  }

  Widget _itemSlot(
    MSXColors colors,
    MSXTabsCardItem item,
    int index,
    int count,
  ) {
    final child = _item(colors, item, index);
    if (visual.iconOnly) {
      return child;
    }
    if (layout == MSXTabsCardLayout.fill || count <= 2) {
      return Expanded(child: child);
    }
    return SizedBox(width: MSXUIConstants.px_68, child: child);
  }

  /// 选项：选中铺底，文字 14 Medium 或 20 盒内 14 图标
  Widget _item(MSXColors colors, MSXTabsCardItem item, int index) {
    final selected = index == _selected;
    final fill = _fillColor(colors, index, selected);
    final foreground = _foreground(colors, selected);
    return GestureDetector(
      key: itemKey(index),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (index != _selected) {
          onChanged?.call(index);
        }
      },
      child: Container(
        height:
            visual.iconOnly ? MSXTabsCardVisual.iconItemSize : double.infinity,
        width: visual.iconOnly ? MSXTabsCardVisual.iconItemSize : null,
        padding: EdgeInsets.symmetric(horizontal: visual.itemPadding),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(visual.itemRadius),
        ),
        child: visual.iconOnly
            ? SvgPicture.asset(
                _iconOf(item, index),
                key: iconKey(index),
                width: MSXTabsCardVisual.iconSize,
                height: MSXTabsCardVisual.iconSize,
                colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
              )
            : Text(
                item.text ?? defaultText,
                key: labelKey(index),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: foreground.s14W500.copyWith(height: 1.3),
              ),
      ),
    );
  }

  Color? _fillColor(MSXColors colors, int index, bool selected) {
    if (!selected) {
      return Colors.transparent;
    }
    if (style == MSXTabsCardStyle.buySell) {
      return index == 0 ? colors.tradeBuy : colors.tradeSell;
    }
    return colors.colorWhite;
  }

  Color _foreground(MSXColors colors, bool selected) {
    if (style == MSXTabsCardStyle.buySell) {
      return selected ? colors.colorWhite : colors.textSecond;
    }
    if (!selected) {
      return size == MSXTabsCardSize.s28 || size == MSXTabsCardSize.s24
          ? colors.textSecond
          : colors.textThird;
    }
    return colors.textFirst;
  }
}
