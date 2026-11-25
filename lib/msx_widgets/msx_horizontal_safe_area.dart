import 'package:msx/msx_widgets/msx_page_spacing.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';

/// 页面底色铺满横向边缘；正文仅消费一次左右安全区，并向旧组件提供真实可用宽度。
/// 上下安全区继续由导航、底栏及页面原有滚动结构负责。
class MSXHorizontalSafeArea extends StatelessWidget {
  const MSXHorizontalSafeArea({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.cvColors().bgFirst,
        child: MSXPageSafeArea(
          top: false,
          bottom: false,
          left: enabled,
          right: enabled,
          child: MSXDuoPane(overrideWidth: enabled, child: child),
        ),
      );
}
