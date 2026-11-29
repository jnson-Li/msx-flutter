import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_metrics.dart';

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
        floatingButtonContent: const MSXDevToolMetrics(),
        // 关闭入口固定在主面板底部；只移除工具层，不重启或清空业务页面。
        panelFooter: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MSXDevToolDebugSwitches(),
            _buildCloseButton(),
          ],
        ),
        child: child!,
      ),
    );
  }

  Widget _buildCloseButton() {
    return Padding(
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
    );
  }
}

class MSXDevToolDebugSwitches extends StatelessWidget {
  const MSXDevToolDebugSwitches({super.key});

  @override
  Widget build(BuildContext context) {
    final navigatorContext = Global.navigatorKey.currentContext;
    final labels = Localizations.of<Lt>(context, Lt) ??
        (navigatorContext == null
            ? null
            : Localizations.of<Lt>(navigatorContext, Lt));
    if (labels == null) return const SizedBox.shrink();
    return ExpansionTile(
      leading: const Icon(Icons.tune),
      title: Text(labels.dev_tool_debug_switches),
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: MSXDevToolConfig.showWebViewAreaListenable,
          builder: (context, enabled, child) => SwitchListTile(
            title: Text(labels.dev_tool_show_webview_area),
            activeTrackColor: const Color(0xFF00C853),
            value: enabled,
            onChanged: MSXDevToolConfig.setShowWebViewArea,
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: MSXDevToolConfig.inspectUncompressedJsonListenable,
          builder: (context, enabled, child) => SwitchListTile(
            title: Text(labels.dev_tool_inspect_uncompressed_json),
            activeTrackColor: const Color(0xFF00C853),
            value: enabled,
            onChanged: MSXDevToolConfig.setInspectUncompressedJson,
          ),
        ),
      ],
    );
  }
}
