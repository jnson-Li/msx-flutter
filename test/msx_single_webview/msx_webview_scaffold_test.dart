import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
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

  testWidgets('普通单屏网页关闭横向安全区时保持原铺满布局', (tester) async {
    await tester.pumpWidget(_host(
      platform: TargetPlatform.iOS,
      padding: const EdgeInsets.only(left: 59, right: 59),
      horizontalSafeArea: false,
    ));
    expect(tester.getRect(find.byKey(_contentKey)),
        const Rect.fromLTRB(0, 0, 800, 600));
  });

  testWidgets('H5自绘返回完整点击区避让Duo圆角，显隐和全屏切换保留网页挂载', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;
    for (final size in [const Size(1100, 700), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      for (final inset in [
        EdgeInsets.zero,
        const EdgeInsets.only(top: 59, bottom: 34),
        const EdgeInsets.only(left: 64, right: 84)
      ]) {
        var hidden = true;
        var full = false;
        late StateSetter update;
        await tester.pumpWidget(
            MaterialApp(home: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return MediaQuery(
            data:
                MediaQueryData(size: size, padding: inset, viewPadding: inset),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(size.width >= 840 || inset.top >= 44 ? 64 : 0),
                child: MSXWebViewScaffold(
                  hideNavigationBar: hidden, fullScreen: full,
                  horizontalSafeArea: true,
                  resizeToAvoidBottomInset: false,
                  appBar: AppBar(),
                  // 仅隔离原生网页，验证同一容器对左上角 H5 按钮的可用矩形。
                  child: SizedBox.expand(
                      key: _contentKey,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: GestureDetector(
                            key: const ValueKey('h5-back'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => taps++,
                            child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(Icons.arrow_back))),
                      )),
                )),
          );
        })));
        final element = tester.element(find.byKey(_contentKey));
        final back = tester.getRect(find.byKey(const ValueKey('h5-back')));
        expect(back.left, inset.left + (size.width >= 840 ? 24 : 0));
        expect(back.top, inset.top + (size.width >= 840 ? 16 : 0));
        final before = taps;
        for (final point in [
          back.topLeft + const Offset(2, 2),
          back.topRight + const Offset(-2, 2),
          back.bottomLeft + const Offset(2, -2),
          back.bottomRight - const Offset(2, 2)
        ]) {
          await tester.tapAt(point);
          await tester.pump();
        }
        expect(taps, before + 4);
        update(() => hidden = false);
        await tester.pump();
        expect(tester.element(find.byKey(_contentKey)), same(element));
        expect(tester.getTopLeft(find.byKey(_contentKey)),
            Offset(inset.left, inset.top + kToolbarHeight));
        update(() {
          hidden = true;
          full = true;
        });
        await tester.pump();
        expect(tester.element(find.byKey(_contentKey)), same(element));
        expect(
            tester.getTopLeft(find.byKey(_contentKey)), Offset(inset.left, 0));
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('真实WebView原生导航高度与公共导航一致，正文不覆盖返回点击区', (tester) async {
    final controller = MSXWebViewController.withoutPlatformView();
    Get.put<MSXWebViewController>(controller);
    addTearDown(Get.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 700);
    addTearDown(tester.view.reset);
    for (final safe in [true, false]) {
      controller.safeArea.value = safe;
      const inset = EdgeInsets.only(top: 24, left: 64, right: 84);
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
        data: const MediaQueryData(
            size: Size(1100, 700), padding: inset, viewPadding: inset),
        child: MSXWebViewScaffold(
          hideNavigationBar: false,
          fullScreen: false,
          horizontalSafeArea: safe,
          resizeToAvoidBottomInset: false,
          appBar: MSXWebViewAppBar(),
          child: const SizedBox.expand(key: _contentKey),
        ),
      )));
      await tester.pumpAndSettle();
      final back =
          tester.getRect(find.byKey(const ValueKey('msx-app-bar-back')));
      final body = tester.getRect(find.byKey(_contentKey));
      expect(
          tester
              .widget<MSXWebViewAppBar>(find.byType(MSXWebViewAppBar))
              .preferredSize
              .height,
          60);
      expect(back.height, 44);
      expect(back.top, inset.top + 16);
      expect(back.left, greaterThanOrEqualTo(inset.left + 24));
      expect(back.bottom, lessThanOrEqualTo(body.top));
      expect(body.top, inset.top + 60);
      expect(tester.takeException(), isNull);
    }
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
