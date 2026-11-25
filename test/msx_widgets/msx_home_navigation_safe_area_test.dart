import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_bar.dart';

void main() {
  testWidgets('真实首页头像44点击区完整避让圆角和刘海，顶部安全区只消费一次', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;
    // 使用内外屏实际逻辑尺寸，横屏左右安全区互换时保留原有头像热区与间距。
    for (final size in [
      const Size(390, 844),
      const Size(466, 678),
      const Size(669, 951),
      const Size(951, 669),
      const Size(1100, 700),
    ]) {
      tester.view.physicalSize = size;
      for (final padding in [
        EdgeInsets.zero,
        const EdgeInsets.only(top: 59, bottom: 34),
        const EdgeInsets.only(left: 84),
        const EdgeInsets.only(right: 84),
        const EdgeInsets.only(left: 64, right: 84),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                padding: padding,
                viewPadding: padding,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(size.width >= 840 || padding.top >= 44 ? 64 : 0),
                child: Scaffold(
                  appBar: PreferredSize(
                    preferredSize: Size.fromHeight(
                      MSXHomeNavigationBar.navigationHeight,
                    ),
                    child: MSXHomeNavigationLayout(
                      height: 44,
                      children: [
                        MSXHomeAvatarButton(onTap: () => taps++),
                        const Expanded(child: SizedBox()),
                        const SizedBox(width: 96),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rect = tester.getRect(find.byKey(const ValueKey('home-avatar')));
        expect(rect.size, const Size(44, 44));
        expect(rect.left, padding.left + (size.width >= 840 ? 24 : 12));
        expect(rect.top, padding.top + (size.width >= 840 ? 16 : 0));
        final before = taps;
        for (final point in [
          rect.topLeft + const Offset(2, 2),
          rect.topRight + const Offset(-2, 2),
          rect.bottomLeft + const Offset(2, -2),
          rect.bottomRight - const Offset(2, 2),
        ]) {
          await tester.tapAt(point);
          await tester.pump();
        }
        expect(taps, before + 4);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('首页侧边安全区压缩搜索宽度时回退图标且保留点击', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    var taps = 0;
    for (final padding in [
      EdgeInsets.zero,
      const EdgeInsets.only(left: 64, right: 84),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              padding: padding,
              viewPadding: padding,
            ),
            child: Scaffold(
              body: MSXHomeNavigationLayout(
                height: 44,
                children: [
                  const MSXHomeAvatarButton(),
                  Expanded(
                    child: MSXHomeSearchSlot(
                      onTap: () => taps++,
                      child: InkWell(
                        key: const ValueKey('full-search'),
                        onTap: () => taps++,
                        child: const SizedBox(height: 32),
                      ),
                    ),
                  ),
                  const SizedBox(width: 96),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final target = find.byKey(
        ValueKey(
          padding == EdgeInsets.zero ? 'full-search' : 'home-compact-search',
        ),
      );
      expect(target, findsOneWidget);
      final before = taps;
      await tester.tap(target);
      await tester.pump();
      expect(taps, before + 1);
      expect(tester.takeException(), isNull);
    }
  });

  // 使用正式首页操作行，按钮及搜索内容用离线替身，避免初始化客服、缓存和网络服务。
  // 依次改变窗口安全区，验证搜索框收缩、操作热区可见及点击回调均正常。
  for (final height in [44.0, 50.0]) {
    testWidgets('首页操作行高度 $height：左右安全区内按钮可见且搜索框弹性收缩', (tester) async {
      await tester.binding.setSurfaceSize(const Size(466, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final taps = <String>[];
      Widget button(String name, double width) => SizedBox(
        key: ValueKey(name),
        width: width,
        height: 44,
        child: InkWell(
          onTap: () => taps.add(name),
          child: const SizedBox.expand(),
        ),
      );

      for (final padding in const [
        EdgeInsets.only(top: 24, right: 84, bottom: 34),
        EdgeInsets.only(top: 24, left: 64, bottom: 34),
        EdgeInsets.only(top: 24, left: 20, right: 64, bottom: 34),
        EdgeInsets.only(top: 24, bottom: 34),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(466, 800),
                padding: padding,
                viewPadding: padding,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Material(
                  key: const ValueKey('background'),
                  child: MSXHomeNavigationLayout(
                    height: height,
                    children: [
                      button('user', 44),
                      Expanded(
                        child: InkWell(
                          key: const ValueKey('search'),
                          onTap: () => taps.add('search'),
                          child: const SizedBox(height: 32),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Row(
                          children: [
                            button('help', 44),
                            const SizedBox(width: 8),
                            button('notice', 44),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final layout = tester.getRect(find.byType(MSXHomeNavigationLayout));
        final background = tester.getRect(
          find.byKey(const ValueKey('background')),
        );
        final user = tester.getRect(find.byKey(const ValueKey('user')));
        final search = tester.getRect(find.byKey(const ValueKey('search')));
        final help = tester.getRect(find.byKey(const ValueKey('help')));
        final notice = tester.getRect(find.byKey(const ValueKey('notice')));
        expect(background.width, 466);
        expect(layout.height, height + padding.top);
        expect(layout.top, 0); // 操作行不重复添加顶部或底部安全区。
        expect(user.left, padding.left + 12);
        expect(notice.right, 466 - padding.right - 12);
        expect(help.width, 44);
        expect(notice.width, 44);
        expect(search.left, user.right);
        expect(search.right, help.left);
        expect(search.width, 466 - padding.horizontal - 24 - 44 - 96);
        for (final name in ['user', 'search', 'help', 'notice']) {
          await tester.tap(find.byKey(ValueKey(name)));
          await tester.pump();
          expect(taps.last, name);
        }
        expect(tester.takeException(), isNull);
      }
      expect(
        taps,
        List.generate(
          4,
          (_) => ['user', 'search', 'help', 'notice'],
        ).expand((names) => names).toList(),
      );
    });
  }
}
