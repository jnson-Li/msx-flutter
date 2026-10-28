import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_scaffold.dart';

const _contentKey = ValueKey('web-content');

// 用普通 Widget 替代原生 WebView，只检查真实容器的安全区几何位置和挂载稳定性。
Widget _host({
  required TargetPlatform platform,
  required EdgeInsets padding,
  bool hideNavigationBar = true,
  bool fullScreen = false,
  bool horizontalSafeArea = true,
  EdgeInsets viewInsets = EdgeInsets.zero,
  SystemUiOverlayStyle? systemOverlayStyle,
}) {
  return MaterialApp(
    theme: ThemeData(platform: platform),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(800, 600),
        padding: padding,
        viewPadding: padding,
        viewInsets: viewInsets,
      ),
      child: MSXWebViewScaffold(
        hideNavigationBar: hideNavigationBar,
        fullScreen: fullScreen,
        horizontalSafeArea: horizontalSafeArea,
        resizeToAvoidBottomInset: false,
        systemOverlayStyle: systemOverlayStyle,
        appBar: AppBar(title: const Text('Native navigation')),
        child: const SizedBox.expand(key: _contentKey),
      ),
    ),
  );
}

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    final padding = platform == TargetPlatform.iOS
        ? const EdgeInsets.only(top: 59, bottom: 34)
        : const EdgeInsets.only(top: 32, bottom: 24);

    testWidgets('$platform 隐藏原生导航栏时正文避让系统顶部', (tester) async {
      await tester.pumpWidget(_host(platform: platform, padding: padding));

      final rect = tester.getRect(find.byKey(_contentKey));
      expect(rect.top, padding.top);
      expect(rect.bottom,
          platform == TargetPlatform.android ? 600 - padding.bottom : 600);
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).appBar, isNull);
      expect(
          MediaQuery.paddingOf(tester.element(find.byKey(_contentKey))).top, 0);
    });

    testWidgets('$platform 显示原生导航栏时不重复添加顶部留白', (tester) async {
      await tester.pumpWidget(_host(
        platform: platform,
        padding: padding,
        hideNavigationBar: false,
      ));

      expect(tester.getTopLeft(find.byKey(_contentKey)).dy,
          padding.top + kToolbarHeight);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('$platform 全屏网页允许延伸至顶部', (tester) async {
      await tester.pumpWidget(_host(
        platform: platform,
        padding: padding,
        fullScreen: true,
        horizontalSafeArea: false,
      ));

      expect(tester.getTopLeft(find.byKey(_contentKey)), Offset.zero);
    });

    testWidgets('$platform 切换原生导航栏保留正文挂载并更新顶部位置', (tester) async {
      await tester.pumpWidget(_host(
        platform: platform,
        padding: padding,
        hideNavigationBar: false,
      ));
      final element = tester.element(find.byKey(_contentKey));

      await tester.pumpWidget(_host(platform: platform, padding: padding));

      expect(tester.element(find.byKey(_contentKey)), same(element));
      expect(tester.getTopLeft(find.byKey(_contentKey)).dy, padding.top);
    });
  }

  testWidgets('Android 键盘弹出时不额外保留底部导航区', (tester) async {
    await tester.pumpWidget(_host(
      platform: TargetPlatform.android,
      padding: const EdgeInsets.only(top: 32, bottom: 24),
      viewInsets: const EdgeInsets.only(bottom: 300),
    ));

    expect(tester.getRect(find.byKey(_contentKey)).bottom, 600);
  });

  testWidgets('横屏时使用系统左右安全区，不写死顶部高度', (tester) async {
    await tester.pumpWidget(_host(
      platform: TargetPlatform.iOS,
      padding: const EdgeInsets.only(left: 59, right: 59, bottom: 21),
    ));

    expect(tester.getRect(find.byKey(_contentKey)),
        const Rect.fromLTRB(59, 0, 741, 600));
  });

  group('页面级状态栏样式', () {
    const padding = EdgeInsets.only(top: 32, bottom: 24);
    final overlayFinder = find.byWidgetPredicate(
        (widget) => widget is AnnotatedRegion<SystemUiOverlayStyle>);

    testWidgets('传入样式且隐藏原生导航栏时，状态栏区域使用该样式', (tester) async {
      await tester.pumpWidget(_host(
        platform: TargetPlatform.android,
        padding: padding,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ));

      expect(overlayFinder, findsOneWidget);
      expect(
        tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(overlayFinder)
            .value,
        SystemUiOverlayStyle.light,
      );
    });

    testWidgets('未传样式时不额外覆盖状态栏，沿用 App 主题', (tester) async {
      await tester.pumpWidget(_host(
        platform: TargetPlatform.android,
        padding: padding,
      ));

      expect(overlayFinder, findsNothing);
    });

    testWidgets('传入样式后切换原生导航栏不重新挂载正文', (tester) async {
      await tester.pumpWidget(_host(
        platform: TargetPlatform.android,
        padding: padding,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ));
      final element = tester.element(find.byKey(_contentKey));

      await tester.pumpWidget(_host(
        platform: TargetPlatform.android,
        padding: padding,
        hideNavigationBar: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ));

      expect(tester.element(find.byKey(_contentKey)), same(element));
    });
  });
}
