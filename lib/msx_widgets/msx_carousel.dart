import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 由 Item / index 推导出的几何，供渲染与单测共用
class MSXCarouselVisual {
  const MSXCarouselVisual({
    required this.itemCount,
    required this.index,
    required this.width,
  });

  /// 夹紧后的段数，对应设计稿 Item=2/3/4/5
  final int itemCount;

  /// 当前高亮段，0 起
  final int index;

  /// 整条指示器宽度 = 段数 × 12
  final double width;

  static const itemWidth = MSXUIConstants.px_12;
  static const itemHeight = MSXUIConstants.px_4;
  static const radius = MSXUIConstants.px_1;
  static const minItemCount = 2;
  static const maxItemCount = 5;
  static const defaultItemCount = 5;

  static int clampItemCount(int count) {
    if (count < minItemCount) {
      return minItemCount;
    }
    if (count > maxItemCount) {
      return maxItemCount;
    }
    return count;
  }

  static int clampIndex(int index, int itemCount) {
    if (index < 0) {
      return 0;
    }
    if (index >= itemCount) {
      return itemCount - 1;
    }
    return index;
  }

  static MSXCarouselVisual resolve({
    required int itemCount,
    required int index,
  }) {
    final count = clampItemCount(itemCount);
    return MSXCarouselVisual(
      itemCount: count,
      index: clampIndex(index, count),
      width: count * itemWidth,
    );
  }
}

/// 设计系统 Carousel 轮播指示器，还原 Figma MSX Carousel
///
/// 默认 Item=5、高亮第一段。每段 12×4、圆角 1；深浅色分别用
/// [MSXColors.textFirst] / [MSXColors.borderSubtle]。
class MSXCarousel extends StatelessWidget {
  const MSXCarousel({
    super.key,
    this.itemCount = MSXCarouselVisual.defaultItemCount,
    this.index = 0,
    this.onChanged,
  });

  /// 对应设计稿 Item，范围 2–5
  final int itemCount;

  /// 当前页，超出范围时夹紧
  final int index;

  /// 点击某一段时回调，热区为该段 12×4
  final ValueChanged<int>? onChanged;

  static const rootKey = Key('msx_carousel');

  static Key itemKey(int index) => Key('msx_carousel_item_$index');

  static Key activeKey(int index) => Key('msx_carousel_active_$index');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXCarouselVisual.resolve(
      itemCount: itemCount,
      index: index,
    );

    // 轨道铺 borderSubtle，高亮段叠 textFirst；外框 1px 圆角填住段间缺口
    return UnconstrainedBox(
      key: rootKey,
      child: Container(
        width: visual.width,
        height: MSXCarouselVisual.itemHeight,
        decoration: BoxDecoration(
          color: colors.borderSubtle,
          borderRadius: BorderRadius.circular(MSXCarouselVisual.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < visual.itemCount; i++)
              _segment(
                index: i,
                active: i == visual.index,
                colors: colors,
              ),
          ],
        ),
      ),
    );
  }

  Widget _segment({
    required int index,
    required bool active,
    required MSXColors colors,
  }) {
    Widget item = MSXCarouselItem(
      key: active ? activeKey(index) : itemKey(index),
      active: active,
      color: active ? colors.textFirst : Colors.transparent,
    );
    if (onChanged != null) {
      item = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged!(index),
        child: item,
      );
    }
    return item;
  }
}

/// 单段指示器，对应设计稿 Carousel/Item 的 Active / Inactive
class MSXCarouselItem extends StatelessWidget {
  const MSXCarouselItem({
    super.key,
    this.active = true,
    this.color,
  });

  /// Status=True 为 Active
  final bool active;

  /// 覆盖默认色；组合条里 Inactive 传透明以露出轨道
  final Color? color;

  static const rootKey = Key('msx_carousel_item');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final fill = color ?? (active ? colors.textFirst : colors.borderSubtle);
    return SizedBox(
      width: MSXCarouselVisual.itemWidth,
      height: MSXCarouselVisual.itemHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(MSXCarouselVisual.radius),
        ),
      ),
    );
  }
}
