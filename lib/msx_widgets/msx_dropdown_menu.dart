import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// DropdownMenu 高度档位，对应设计稿 Size=40/32
enum MSXDropdownMenuSize {
  /// 单项高 44，14 Regular，图标 20
  s40(MSXUIConstants.px_44, MSXUIConstants.px_20),

  /// 单项高 32，12 Regular，图标 16
  s32(MSXUIConstants.px_32, MSXUIConstants.px_16);

  const MSXDropdownMenuSize(this.itemHeight, this.iconSize);

  final double itemHeight;
  final double iconSize;
}

/// DropdownMenu 单条配置
class MSXDropdownMenuItem {
  const MSXDropdownMenuItem({
    required this.label,
    this.icon,
    this.more = false,
    this.onTap,
  });

  /// 选项文案，只展示一行
  final String label;

  /// 左侧 SVG 路径；[MSXDropdownMenu.showIcon] 为 true 时展示
  final String? icon;

  /// 是否在右侧展示 12 箭头，对应设计属性 More
  final bool more;

  /// 点击回调；由 [showMSXDropdownMenu] 负责关闭弹层
  final VoidCallback? onTap;
}

/// 由 Focus 推导出的选项颜色，供渲染与单测共用
class MSXDropdownMenuItemVisual {
  const MSXDropdownMenuItemVisual({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;

  /// Focus 使用 cellClick 底，Default 透明
  static MSXDropdownMenuItemVisual resolve({
    required MSXColors colors,
    required bool focused,
  }) {
    return MSXDropdownMenuItemVisual(
      background: focused ? colors.cellClick : Colors.transparent,
      foreground: colors.textFirst,
    );
  }
}

/// 设计系统 DropdownMenu 下拉菜单，还原 Figma MSX PopMenu
///
/// 只定义菜单卡片本身，不含定位。默认 Size=40、Icon=False。
/// 卡片宽度随内容收缩，选项行拉满卡片。
class MSXDropdownMenu extends StatelessWidget {
  const MSXDropdownMenu({
    super.key,
    required this.items,
    this.size = MSXDropdownMenuSize.s40,
    this.showIcon = false,
    this.width,
  });

  /// 菜单选项，More 项按规范放在最后
  final List<MSXDropdownMenuItem> items;

  /// 40 或 32，决定单项高度、字号和图标尺寸
  final MSXDropdownMenuSize size;

  /// 是否展示左侧前缀图标，对应设计属性 Icon
  final bool showIcon;

  /// 固定宽度；为空时按内容收缩
  final double? width;

  static const chevronIcon = 'assets/images/icon/chevron_right.svg';
  static const moreIcon = 'assets/images/icon/more_horizontal_circle.svg';

  static Key itemKey(int index) => Key('msx_dropdown_menu_item_$index');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 菜单卡片：白底、1 描边、6 圆角、上下 6 内边距，阴影 0/4/14
    final menu = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
        border: Border.all(color: colors.borderDefault),
        boxShadow: [
          BoxShadow(
            color: colors.bgShadow,
            offset: const Offset(0, 4),
            blurRadius: MSXUIConstants.px_14,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++)
              KeyedSubtree(
                key: itemKey(i),
                child: MSXDropdownMenuItemButton(
                  item: items[i],
                  size: size,
                  showIcon: showIcon,
                ),
              ),
          ],
        ),
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: menu);
    }
    return IntrinsicWidth(child: menu);
  }
}

/// 单条菜单行：整行是点击热区，Focus 时底色为 cellClick
class MSXDropdownMenuItemButton extends StatefulWidget {
  const MSXDropdownMenuItemButton({
    super.key,
    required this.item,
    this.size = MSXDropdownMenuSize.s40,
    this.showIcon = false,
    this.forceFocused = false,
  });

  final MSXDropdownMenuItem item;
  final MSXDropdownMenuSize size;
  final bool showIcon;

  /// 展示页预览 Focus 外观，不改变真实点击逻辑
  final bool forceFocused;

  @override
  State<MSXDropdownMenuItemButton> createState() =>
      _MSXDropdownMenuItemButtonState();
}

class _MSXDropdownMenuItemButtonState extends State<MSXDropdownMenuItemButton> {
  bool _focused = false;

  bool get _showFocused => widget.forceFocused || _focused;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXDropdownMenuItemVisual.resolve(
      colors: colors,
      focused: _showFocused,
    );
    final size = widget.size;
    final isLarge = size == MSXDropdownMenuSize.s40;
    final horizontal =
        isLarge ? MSXUIConstants.spacing16 : MSXUIConstants.spacing12;
    final iconPath = _prefixIcon();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _focused = true),
      onTapUp: (_) => setState(() => _focused = false),
      onTapCancel: () => setState(() => _focused = false),
      onTap: widget.item.onTap,
      child: ColoredBox(
        color: visual.background,
        child: SizedBox(
          height: size.itemHeight,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            // 左侧图标+文案；More 时箭头靠右，与文案间距 4
            child: Row(
              mainAxisAlignment: widget.item.more
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.showIcon && iconPath != null) ...[
                      _icon(iconPath, size.iconSize, visual.foreground),
                      const SizedBox(width: MSXUIConstants.spacing8),
                    ],
                    _label(visual, isLarge),
                  ],
                ),
                if (widget.item.more)
                  Padding(
                    padding:
                        const EdgeInsets.only(left: MSXUIConstants.spacing4),
                    child: _icon(
                      MSXDropdownMenu.chevronIcon,
                      MSXUIConstants.px_12,
                      visual.foreground,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _prefixIcon() {
    if (widget.item.icon != null && widget.item.icon!.isNotEmpty) {
      return widget.item.icon;
    }
    if (widget.item.more) {
      return MSXDropdownMenu.moreIcon;
    }
    return null;
  }

  Widget _label(MSXDropdownMenuItemVisual visual, bool isLarge) {
    final style =
        (isLarge ? visual.foreground.s14W400 : visual.foreground.s12W400)
            .copyWith(height: 1.3);
    return Text(
      widget.item.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  /// 前缀与 More 箭头：外框等于叶子尺寸，颜色走 currentColor
  Widget _icon(String asset, double size, Color color) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(
        asset,
        width: size,
        height: size,
        theme: SvgTheme(currentColor: color),
      ),
    );
  }
}

/// 弹出设计系统 DropdownMenu，点击遮罩关闭；选项点击后先关再回调
Future<void> showMSXDropdownMenu(
  BuildContext context, {
  required List<MSXDropdownMenuItem> items,
  MSXDropdownMenuSize size = MSXDropdownMenuSize.s40,
  bool showIcon = false,
  Offset? offset,
  GlobalKey? anchorKey,
  double? width,
}) {
  final position = _resolveOffset(offset: offset, anchorKey: anchorKey);
  // 坐标来自 localToGlobal，必须铺满全屏；套 SafeArea 会把菜单再往下/右推一截
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (dialogContext, _, __) {
      return Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned(
              left: position.dx,
              top: position.dy,
              child: MSXDropdownMenu(
                items: [
                  for (final item in items)
                    MSXDropdownMenuItem(
                      label: item.label,
                      icon: item.icon,
                      more: item.more,
                      onTap: () {
                        Navigator.of(dialogContext).pop();
                        item.onTap?.call();
                      },
                    ),
                ],
                size: size,
                showIcon: showIcon,
                width: width,
              ),
            ),
          ],
        ),
      );
    },
  );
}

Offset _resolveOffset({Offset? offset, GlobalKey? anchorKey}) {
  if (offset != null) {
    return offset;
  }
  final box = anchorKey?.currentContext?.findRenderObject() as RenderBox?;
  if (box != null && box.hasSize) {
    final origin = box.localToGlobal(Offset.zero);
    return Offset(origin.dx, origin.dy + box.size.height + 4);
  }
  return const Offset(16, 120);
}
