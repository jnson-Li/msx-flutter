import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_mana/src/widgets/float_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_host.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_net_env.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

void main() {
  testWidgets('network close hides tools and preserves the business page',
      (tester) async {
    loadDevOpenConfig();
    final manager = ManaPluginManager.instance;
    manager.setManaPluginManagerVisibility(false);
    manager.deactivateManaPluggable(manager.activatedManaPluggable);
    addTearDown(() {
      manager.deactivateManaPluggable(manager.activatedManaPluggable);
      manager.setManaPluginManagerVisibility(false);
      MSXDevToolConfig.setDevOpenForCurrentRun(true);
    });

    // 使用真实网络配置面板和 Mana 浮层，保留打开、点击和移除的完整时序。
    final fieldKey = GlobalKey();
    await tester.pumpWidget(MSXDevToolHost(
      child: MaterialApp(
        home: Scaffold(body: TextField(key: fieldKey)),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'retained page state');
    final fieldState = fieldKey.currentState;
    expect(find.byType(FloatButton), findsOneWidget);

    manager.activateManaPluggable(const MSXJCDevTool());
    await tester.pumpAndSettle();
    final closeButton = find.text('关闭调试工具');
    await tester.scrollUntilVisible(closeButton, 400,
        scrollable: find
            .descendant(
                of: find.byType(MSXJCDevTool),
                matching: find.byType(Scrollable))
            .first);
    await tester.tap(closeButton);
    await tester.pumpAndSettle();

    expect(MSXDevToolConfig.devOpen, isFalse);
    expect(find.byType(FloatButton), findsNothing);
    expect(find.byType(MSXJCDevTool), findsNothing);
    expect(fieldKey.currentState, same(fieldState));
    expect(find.text('retained page state'), findsOneWidget);
    // 后续业务重建不能重新显示工具；真正的新启动则从默认开启状态恢复。
    await tester.pump();
    expect(find.byType(FloatButton), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    manager.deactivateManaPluggable(manager.activatedManaPluggable);
    loadDevOpenConfig();
    await tester.pumpWidget(const MSXDevToolHost(
      child: MaterialApp(home: Scaffold(body: Text('new run'))),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(FloatButton), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
