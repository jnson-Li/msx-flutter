import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  Widget buildThemedApp({
    required bool isDark,
    required WidgetBuilder builder,
  }) {
    return MSXAppTheme(
      theme: isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
        home: Scaffold(
          body: Builder(builder: builder),
        ),
      ),
    );
  }

  testWidgets('普通页面在白天模式下进度指示器颜色为黑色', (tester) async {
    Color? resolvedColor;
    await tester.pumpWidget(buildThemedApp(
      isDark: false,
      builder: (context) {
        resolvedColor = resolveWebViewProgressColor(
          context: context,
          isDarkOnlyPage: false,
        );
        return const SizedBox.shrink();
      },
    ));

    expect(resolvedColor, const Color(0xFF000000));
  });

  testWidgets('普通页面在暗夜模式下进度指示器颜色为白色', (tester) async {
    Color? resolvedColor;
    await tester.pumpWidget(buildThemedApp(
      isDark: true,
      builder: (context) {
        resolvedColor = resolveWebViewProgressColor(
          context: context,
          isDarkOnlyPage: false,
        );
        return const SizedBox.shrink();
      },
    ));

    expect(resolvedColor, const Color(0xFFFFFFFF));
  });

  testWidgets('仅暗黑 H5（如福利中心）在白天模式下进度指示器颜色固定为白色', (tester) async {
    Color? resolvedColor;
    await tester.pumpWidget(buildThemedApp(
      isDark: false,
      builder: (context) {
        resolvedColor = resolveWebViewProgressColor(
          context: context,
          isDarkOnlyPage: true,
        );
        return const SizedBox.shrink();
      },
    ));

    expect(resolvedColor, const Color(0xFFFFFFFF));
  });

  testWidgets('仅暗黑 H5（如福利中心）在暗夜模式下进度指示器颜色保持为白色', (tester) async {
    Color? resolvedColor;
    await tester.pumpWidget(buildThemedApp(
      isDark: true,
      builder: (context) {
        resolvedColor = resolveWebViewProgressColor(
          context: context,
          isDarkOnlyPage: true,
        );
        return const SizedBox.shrink();
      },
    ));

    expect(resolvedColor, const Color(0xFFFFFFFF));
  });
}
