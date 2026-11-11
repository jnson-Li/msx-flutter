import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 合伙人后台测试共用的 App 外壳：浅色主题 + 简体中文本地化。
Widget buildConsoleTestApp(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: child,
    ),
  );
}

/// 挂载后台页面前初始化本地化 Mock，并给出足够高的视口，避免长页面被裁掉。
Future<void> setUpConsoleTest(WidgetTester tester) async {
  await Lokalise.initMock();
  MSXConsoleMock.latency = Duration.zero;
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// 挂载页面并等待本地化代理异步加载完成。
Future<void> pumpConsoleApp(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(buildConsoleTestApp(child));
  await tester.pumpAndSettle();
}

/// 挂载含持续动画（如加载转圈）的页面：只推进固定帧数，不等待动画结束。
Future<void> pumpConsoleFrames(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(buildConsoleTestApp(child));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// 读取当前语言的文案对象，用于断言页面上的可见文案。
Lt consoleL10n(WidgetTester tester) {
  return Lt.of(tester.element(find.byType(Scaffold).first));
}

/// 点击弹窗上方的遮罩关闭底部弹窗（后台弹窗不提供右上角关闭按钮）。
Future<void> dismissConsoleSheetByBarrier(WidgetTester tester) async {
  await tester.tapAt(const Offset(20, 20));
  await tester.pumpAndSettle();
}

/// 后台弹窗统一样式：顶部有拖拽横条，没有右上角关闭按钮。
void expectConsoleSheetChrome() {
  expect(find.byKey(MSXModal.dragHandleKey), findsOneWidget);
  expect(find.byKey(MSXModal.closeButtonKey), findsNothing);
}
