import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';

/// 只切换 Mana 工具层，保持业务导航树与页面状态；监听随组件销毁自动释放。
class MSXDevToolHost extends StatelessWidget {
  const MSXDevToolHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: MSXDevToolConfig.devOpenListenable,
      child: child,
      builder: (context, enabled, child) => ManaWidget(
        enable: enabled,
        child: child!,
      ),
    );
  }
}
