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
        // 关闭入口固定在主面板底部；只移除工具层，不重启或清空业务页面。
        panelFooter: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => MSXDevToolConfig.setDevOpenForCurrentRun(false),
              icon: const Icon(Icons.power_settings_new, size: 18),
              label: const Text('关闭调试工具'),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF4B5563),
                side: const BorderSide(color: Color(0xFFD1D5DB)),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
        child: child!,
      ),
    );
  }
}
