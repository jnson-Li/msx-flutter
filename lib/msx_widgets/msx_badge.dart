import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 徽标形态，对应设计稿 Type 的三类用法
///
/// Figma 的 1-9 / 10-99 / 99+ 由 [MSXBadgeType.digit] + [MSXBadge.count] 推导，
/// 避免红点与数字同时存在。
enum MSXBadgeType {
  /// 6px 红点
  dot,

  /// 数字徽标，按 count 切换 1-9 / 10-99 / 99+
  digit,

  /// New 标签
  tag,
}

/// 徽标挂载宿主，用于 [MSXBadgeAnchor]
enum MSXBadgeHost {
  /// 图标右上角半重叠
  icon,

  /// 文案右上角半重叠
  text,
}

/// 与 Figma Type 一一对应的视觉变体，供渲染与单测共用
enum MSXBadgeVariant {
  /// Type=Dot
  dot,

  /// Type=1-9
  digit1To9,

  /// Type=10-99
  digit10To99,

  /// Type=99+
  digit99Plus,

  /// Type=New
  tag,
}

/// 由 Type / count 推导出的几何与文案
class MSXBadgeVisual {
  const MSXBadgeVisual({
    required this.variant,
    required this.height,
    required this.minWidth,
    required this.horizontalPadding,
    required this.fontSize,
    required this.label,
  });

  /// 对应设计稿 Type
  final MSXBadgeVariant variant;

  /// 胶囊高度；Dot 时同时等于边长
  final double height;

  /// 1-9 / Dot 为正方形边长，其余 hug 文案
  final double minWidth;

  /// 10-99 / 99+ 为 3.5，New 为 4
  final double horizontalPadding;

  /// Digit=10，Tag=12，Dot=0
  final double fontSize;

  /// 展示文案；Dot 为空
  final String label;

  bool get isDot => variant == MSXBadgeVariant.dot;

  bool get isTag => variant == MSXBadgeVariant.tag;

  static const overflowMax = 99;
  static const overflowLabel = '99+';
  static const defaultTagLabel = 'New';

  static MSXBadgeVisual resolve({
    required MSXBadgeType type,
    int? count,
    String? text,
  }) {
    switch (type) {
      case MSXBadgeType.dot:
        return const MSXBadgeVisual(
          variant: MSXBadgeVariant.dot,
          height: MSXUIConstants.px_6,
          minWidth: MSXUIConstants.px_6,
          horizontalPadding: 0,
          fontSize: 0,
          label: '',
        );
      case MSXBadgeType.tag:
        final tag = text == null || text.isEmpty ? defaultTagLabel : text;
        return MSXBadgeVisual(
          variant: MSXBadgeVariant.tag,
          height: MSXUIConstants.px_16,
          minWidth: 0,
          horizontalPadding: MSXUIConstants.px_4,
          fontSize: MSXUIConstants.textSize12,
          label: tag,
        );
      case MSXBadgeType.digit:
        // 超过 99 固定 99+；负数按 0 处理，避免红点与数字并存
        final value = count ?? 1;
        final safeCount = value < 0 ? 0 : value;
        if (safeCount > overflowMax) {
          return const MSXBadgeVisual(
            variant: MSXBadgeVariant.digit99Plus,
            height: MSXUIConstants.px_14,
            minWidth: 0,
            horizontalPadding: MSXUIConstants.px_3_5,
            fontSize: MSXUIConstants.textSize10,
            label: overflowLabel,
          );
        }
        if (safeCount >= 10) {
          return MSXBadgeVisual(
            variant: MSXBadgeVariant.digit10To99,
            height: MSXUIConstants.px_14,
            minWidth: 0,
            horizontalPadding: MSXUIConstants.px_3_5,
            fontSize: MSXUIConstants.textSize10,
            label: '$safeCount',
          );
        }
        return MSXBadgeVisual(
          variant: MSXBadgeVariant.digit1To9,
          height: MSXUIConstants.px_14,
          minWidth: MSXUIConstants.px_14,
          horizontalPadding: 0,
          fontSize: MSXUIConstants.textSize10,
          label: '$safeCount',
        );
    }
  }
}

/// 徽标相对自身尺寸的平移，(0.5, -0.5) 让中心落在宿主右上角
class MSXBadgePlacement {
  const MSXBadgePlacement({
    required this.dx,
    required this.dy,
  });

  /// 向右为正，单位是徽标自身宽度
  final double dx;

  /// 向上为负，单位是徽标自身高度
  final double dy;

  /// 半重叠：一半压在宿主上，一半溢出到右上角外侧
  static const overlap = MSXBadgePlacement(dx: 0.5, dy: -0.5);

  static MSXBadgePlacement resolve({
    required MSXBadgeType type,
    required MSXBadgeHost host,
  }) {
    // 图标 / 文案都按自身宽高半重叠，99+、New 等宽徽标也能对齐角点
    switch (host) {
      case MSXBadgeHost.icon:
      case MSXBadgeHost.text:
        switch (type) {
          case MSXBadgeType.dot:
          case MSXBadgeType.digit:
          case MSXBadgeType.tag:
            return overlap;
        }
    }
  }
}

/// 设计系统 Badge 徽标，还原 Figma MSX Badge
///
/// 默认 Type=Dot。Digit 按 [count] 自动截断为 99+；Tag 默认文案 New。
/// 点击热区仅为徽标本身。深浅色共用 text/error 与 primary。
class MSXBadge extends StatelessWidget {
  const MSXBadge({
    super.key,
    this.type = MSXBadgeType.dot,
    this.count,
    this.text,
    this.onTap,
  });

  const MSXBadge.dot({
    super.key,
    this.onTap,
  })  : type = MSXBadgeType.dot,
        count = null,
        text = null;

  const MSXBadge.digit({
    super.key,
    this.count = 1,
    this.onTap,
  })  : type = MSXBadgeType.digit,
        text = null;

  const MSXBadge.tag({
    super.key,
    this.text,
    this.onTap,
  })  : type = MSXBadgeType.tag,
        count = null;

  /// 对应设计稿 Type
  final MSXBadgeType type;

  /// Digit 数字；>99 展示 99+
  final int? count;

  /// Tag 文案，空则使用 New
  final String? text;

  /// 整颗徽标热区，对应交互规范「点击热区」
  final VoidCallback? onTap;

  static const rootKey = Key('msx_badge');
  static const labelKey = Key('msx_badge_label');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXBadgeVisual.resolve(
      type: type,
      count: count,
      text: text,
    );
    final background = visual.isTag ? colors.primary : colors.textError;
    final foreground = visual.isTag ? MSXJCBaseColor.black : colors.white;

    // 红点为正方形；数字 / Tag 为全圆角胶囊。外层松开宽度约束，避免被父级拉满一行
    Widget badge;
    if (visual.isDot) {
      badge = SizedBox(
        width: visual.minWidth,
        height: visual.height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
          ),
        ),
      );
    } else {
      badge = Container(
        height: visual.height,
        constraints: BoxConstraints(minWidth: visual.minWidth),
        padding: EdgeInsets.symmetric(horizontal: visual.horizontalPadding),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            visual.label,
            key: labelKey,
            maxLines: 1,
            softWrap: false,
            style: (visual.isTag ? foreground.s12W500 : foreground.s10W500)
                .copyWith(height: 1.3),
          ),
        ),
      );
    }

    if (onTap != null) {
      badge = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: badge,
      );
    }

    return UnconstrainedBox(
      key: rootKey,
      child: badge,
    );
  }
}

/// 把徽标挂到图标或文案右上角，中心与角点重合形成半重叠
class MSXBadgeAnchor extends StatelessWidget {
  const MSXBadgeAnchor({
    super.key,
    required this.child,
    required this.badge,
    this.host = MSXBadgeHost.icon,
  });

  /// 被标记的图标或文案
  final Widget child;

  /// 右上角徽标
  final MSXBadge badge;

  /// 挂载宿主，目前与图标/文案共用半重叠
  final MSXBadgeHost host;

  static const rootKey = Key('msx_badge_anchor');
  static const overlapKey = Key('msx_badge_anchor_overlap');

  @override
  Widget build(BuildContext context) {
    final placement = MSXBadgePlacement.resolve(
      type: badge.type,
      host: host,
    );
    // 先贴宿主右上角，再按自身宽高平移一半，中心落在角点上
    return Stack(
      key: rootKey,
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: 0,
          right: 0,
          child: FractionalTranslation(
            key: overlapKey,
            translation: Offset(placement.dx, placement.dy),
            child: badge,
          ),
        ),
      ],
    );
  }
}
