import 'package:flutter/material.dart';

/// 页面内容边距与系统避让独立：普通侧为 16，有系统侧边区域的一侧为 8。
class MSXPageSpacing {
  static EdgeInsets horizontal(BuildContext context,
      {double top = 0, double bottom = 0}) {
    final safe =
        _PageSideInsets.maybeOf(context)?.insets ?? _readInsets(context);
    return EdgeInsets.fromLTRB(
        safe.left > 0 ? 8 : 16, top, safe.right > 0 ? 8 : 16, bottom);
  }

  static EdgeInsets _readInsets(BuildContext context) {
    final media = MediaQuery.of(context);
    return EdgeInsets.only(
      left:
          media.padding.left > 0 ? media.padding.left : media.viewPadding.left,
      right: media.padding.right > 0
          ? media.padding.right
          : media.viewPadding.right,
    );
  }
}

/// 在 SafeArea 消费 inset 前记录当前窗口的左右信息，供正文和弹层动态读取。
/// 嵌套作用域保留外层信息，不以设备名称或主屏尺寸猜测；窗口变化由 MediaQuery 通知。
class MSXPageSpacingScope extends StatelessWidget {
  const MSXPageSpacingScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _PageSideInsets(
        insets: _PageSideInsets.maybeOf(context)?.insets ??
            MSXPageSpacing._readInsets(context),
        child: child,
      );
}

class _PageSideInsets extends InheritedWidget {
  const _PageSideInsets({required this.insets, required super.child});

  final EdgeInsets insets;

  static _PageSideInsets? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PageSideInsets>();

  @override
  bool updateShouldNotify(_PageSideInsets oldWidget) =>
      oldWidget.insets != insets;
}

/// 与 SafeArea 一样只消费一次系统避让，同时让内部布局知道被消费的是哪一侧。
class MSXPageSafeArea extends StatelessWidget {
  const MSXPageSafeArea({
    super.key,
    required this.child,
    this.top = true,
    this.bottom = true,
    this.left = true,
    this.right = true,
  });

  final Widget child;
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;

  @override
  Widget build(BuildContext context) => MSXPageSpacingScope(
        child: SafeArea(
          top: top,
          bottom: bottom,
          left: left,
          right: right,
          child: child,
        ),
      );
}
