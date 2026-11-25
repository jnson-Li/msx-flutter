import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_fullscreen_view.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

const _insets = [
  EdgeInsets.zero,
  EdgeInsets.only(top: 59, bottom: 34),
  EdgeInsets.only(left: 64),
  EdgeInsets.only(right: 84),
  EdgeInsets.only(top: 24, left: 64, right: 20, bottom: 34),
];

Widget _host(Size size, EdgeInsets padding, Widget child) => MaterialApp(
      home: MediaQuery(
        data:
            MediaQueryData(size: size, padding: padding, viewPadding: padding),
        // 模拟系统对圆角窗口的实际裁切，点击区不能只在逻辑矩形里可用。
        child: ClipRRect(
            // 内屏缺少圆角 inset，验证额外留白；普通无 inset 单屏按方角窗口，
            // 普通刘海屏继续以真实顶部安全区加圆角裁切验证完整点击区域。
            borderRadius: BorderRadius.circular(
                size.width >= 840 && size.height >= 480 || padding.top >= 44
                    ? 64
                    : 0),
            child: child),
      ),
    );

void main() {
  testWidgets('普通单屏恢复44导航高度和原始间距，返回保持完整点击区', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;
    for (final size in [const Size(390, 844), const Size(430, 900)]) {
      tester.view.physicalSize = size;
      const inset = EdgeInsets.only(top: 59, right: 24);
      await tester.pumpWidget(_host(
          size,
          inset,
          Scaffold(
            appBar: MSXJCAppBar(
                title: 'normal',
                onWillPop: () {
                  taps++;
                  return false;
                }),
            body: const SizedBox.expand(key: ValueKey('normal-body')),
          )));
      await tester.pumpAndSettle();
      final bar = tester.widget<MSXJCAppBar>(find.byType(MSXJCAppBar));
      final back =
          tester.getRect(find.byKey(const ValueKey('msx-app-bar-back')));
      expect(bar.preferredSize.height, 44);
      expect(back.left, 0);
      expect(back.top, 59);
      expect(back.width, 56);
      expect(back.height, 44);
      expect(
          tester.getTopLeft(find.byKey(const ValueKey('normal-body'))).dy, 103);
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
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('同一导航展开折叠后自动恢复高度和侧距', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 700);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
      appBar: MSXJCAppBar(title: 'resize'),
      body: SizedBox.expand(key: ValueKey('resized-body')),
    )));
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.byKey(const ValueKey('resized-body'))).dy, 60);
    expect(tester.getTopLeft(find.byKey(const ValueKey('msx-app-bar-back'))),
        const Offset(24, 16));
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.byKey(const ValueKey('resized-body'))).dy, 44);
    expect(tester.getTopLeft(find.byKey(const ValueKey('msx-app-bar-back'))),
        Offset.zero);
    tester.view.physicalSize = const Size(1100, 700);
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.byKey(const ValueKey('resized-body'))).dy, 60);
    expect(tester.getTopLeft(find.byKey(const ValueKey('msx-app-bar-back'))),
        const Offset(24, 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('公共导航返回完整44点击区避让刘海、圆角和两侧系统区', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var backTaps = 0;
    var actionTaps = 0;
    for (final size in const [
      Size(390, 844),
      Size(844, 390),
      Size(1100, 700)
    ]) {
      tester.view.physicalSize = size;
      for (final padding in _insets) {
        await tester.pumpWidget(_host(
            size,
            padding,
            Scaffold(
              appBar: MSXJCAppBar(
                isDark: false,
                titleWidgetCenter: true,
                titleWidget: const Text('VERYLONGTOKENNAME/USDT',
                    key: ValueKey('safe-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                onWillPop: () {
                  backTaps++;
                  return false;
                },
                actions: [
                  GestureDetector(
                    key: const ValueKey('safe-action'),
                    onTap: () => actionTaps++,
                    child: const SizedBox(
                        width: 44, height: 44, child: Icon(Icons.share)),
                  )
                ],
              ),
              body: const SizedBox.expand(),
            )));
        await tester.pumpAndSettle();
        final back = find.descendant(
            of: find.byType(MSXJCAppBar), matching: find.byType(InkWell));
        final rect = tester.getRect(back);
        final expanded = size.width >= 840 && size.height >= 480;
        expect(rect.width, greaterThanOrEqualTo(44));
        expect(rect.height, greaterThanOrEqualTo(44));
        expect(rect.left, greaterThanOrEqualTo(padding.left + (expanded ? 24 : 0)));
        expect(rect.top, greaterThanOrEqualTo(padding.top + (expanded ? 16 : 0)));
        expect(rect.right, lessThanOrEqualTo(size.width - padding.right));
        final action =
            tester.getRect(find.byKey(const ValueKey('safe-action')));
        final title = tester.getRect(find.byKey(const ValueKey('safe-title')));
        expect(
            action.right, lessThanOrEqualTo(size.width - padding.right - (expanded ? 24 : 16)));
        expect(title.left, greaterThanOrEqualTo(rect.right + 8));
        expect(title.right, lessThanOrEqualTo(action.left - 8));
        final before = backTaps;
        for (final point in [
          rect.topLeft + const Offset(2, 2),
          rect.topRight + const Offset(-2, 2),
          rect.bottomLeft + const Offset(2, -2),
          rect.bottomRight - const Offset(2, 2)
        ]) {
          await tester.tapAt(point);
          await tester.pump();
        }
        expect(backTaps, before + 4,
            reason: '$size / $padding: all corners must be tappable');
        final actionsBefore = actionTaps;
        await tester.tap(find.byKey(const ValueKey('safe-action')));
        await tester.pump();
        expect(actionTaps, actionsBefore + 1);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('内嵌导航只消费一次安全区，底部Tab保留正确高度', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const padding = EdgeInsets.only(top: 59, left: 30, right: 84);
    await tester.pumpWidget(_host(
      const Size(600, 900),
      padding,
      SafeArea(
          bottom: false,
          child: Column(children: [
            MSXJCAppBar(
                spaceBar: false,
                isDark: false,
                title: 'title',
                onWillPop: () => false,
                bottom: const PreferredSize(
                    preferredSize: Size.fromHeight(28),
                    child: SizedBox(
                        key: ValueKey('safe-bottom'),
                        height: 28,
                        width: double.infinity))),
            const Expanded(child: SizedBox()),
          ])),
    ));
    await tester.pumpAndSettle();
    final back = find.descendant(
        of: find.byType(MSXJCAppBar), matching: find.byType(InkWell));
    expect(tester.getTopLeft(back), const Offset(30, 59));
    expect(tester.getSize(find.byType(MSXJCAppBar)).height, 44 + 28);
    final bottom = tester.getRect(find.byKey(const ValueKey('safe-bottom')));
    expect(bottom.left, 30);
    expect(bottom.right, 600 - 84);
    expect(tester.takeException(), isNull);
  });

  testWidgets('全屏K线返回按钮的完整点击区避让圆角并响应安全区变化', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var exits = 0;
    var cleanups = 0;
    for (final size in const [Size(390, 844), Size(1100, 700)]) {
      tester.view.physicalSize = size;
      for (final padding in _insets) {
        for (var corner = 0; corner < 4; corner++) {
          await tester.pumpWidget(_host(
              size,
              padding,
              MSXKlineFullscreenView(
                key: UniqueKey(),
                header: const SizedBox(height: 48, child: Text('NVDAUSDT')),
                body: const Text('chart'),
                onBeforeExit: () => cleanups++,
                onExitFullscreen: () => exits++,
              )));
          await tester.pumpAndSettle();
          final rect = tester
              .getRect(find.byKey(const ValueKey('kline-fullscreen-exit')));
          final expanded = size.width >= 840 && size.height >= 480;
          expect(rect.width, greaterThanOrEqualTo(44));
          expect(rect.height, greaterThanOrEqualTo(44));
          expect(rect.left, greaterThanOrEqualTo(padding.left + (expanded ? 24 : 0)));
          expect(rect.top, greaterThanOrEqualTo(padding.top + (expanded ? 16 : 0)));
          expect(
              rect.right, lessThanOrEqualTo(size.width - padding.right - (expanded ? 24 : 0)));
          final points = [
            rect.topLeft + const Offset(2, 2),
            rect.topRight + const Offset(-2, 2),
            rect.bottomLeft + const Offset(2, -2),
            rect.bottomRight - const Offset(2, 2)
          ];
          final before = exits;
          await tester.tapAt(points[corner]);
          await tester.pump();
          expect(exits, before + 1,
              reason: '$size / $padding / corner $corner');
          expect(cleanups, exits);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
