import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_page.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_theme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

void main() {
  /// App 主题固定为浅色，用来验证 loading 配色跟随页面背景而不是 App 主题。
  Widget host(Color pageBackground) {
    return MaterialApp(
      theme: ThemeData(brightness: Brightness.light),
      home: Scaffold(
        backgroundColor: pageBackground,
        body: MSXWebGameLoadingView(background: pageBackground),
      ),
    );
  }

  MSXLogoRefreshPainter painter(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((w) => w.painter)
      .whereType<MSXLogoRefreshPainter>()
      .single;

  testWidgets('使用全局 Logo loading，且不显示文字', (tester) async {
    await tester.pumpWidget(host(MSXWebGamePageColors.dark.background));
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('深色页面背景（H5 深色主题）：使用深色模式的描边配色', (tester) async {
    await tester.pumpWidget(host(MSXWebGamePageColors.dark.background));
    expect(painter(tester).trackColor, MSXLogoLoadingIndicator.darkTrackColor);
    expect(
        painter(tester).strokeColor, MSXLogoLoadingIndicator.darkStrokeColor);
  });

  testWidgets('浅色页面背景（H5 浅色主题）：使用浅色模式的描边配色', (tester) async {
    await tester.pumpWidget(host(MSXWebGamePageColors.light.background));
    expect(painter(tester).trackColor, MSXLogoLoadingIndicator.lightTrackColor);
    expect(
        painter(tester).strokeColor, MSXLogoLoadingIndicator.lightStrokeColor);
  });
}
