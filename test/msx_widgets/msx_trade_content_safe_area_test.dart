import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_pages/msx_main_trade_page.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_nav_bar_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_widget/msx_home_tab_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_order_layout.dart';

void main() {
  // 仅挂载实际交易布局和导航组件，表单/盘口内容使用无网络替身，
  // 验证普通与 RWA 合约共用的布局边界，不启动账户接口或 WebSocket。
  for (final market in ['ordinary', 'rwa']) {
    testWidgets('$market 交易正文避让侧边区域，盘口尺寸正确且 TabBar 保持全宽', (tester) async {
      await tester.binding.setSurfaceSize(const Size(466, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final preference = ValueNotifier<int?>(0);
      addTearDown(preference.dispose);
      final reportedWidths = <String, double>{};
      var feeTaps = 0;
      final tabs = List.generate(
        5,
        (i) => MSXNavItemData(
          path: MsximageAsset.assetSvgMsxIconsNavTabHomeInactive,
          activePath: MsximageAsset.assetSvgMsxIconsNavTabHomeActive,
          label: 'Tab $i',
        ),
      );

      for (final padding in const [
        EdgeInsets.only(right: 84, bottom: 34),
        EdgeInsets.only(left: 64, bottom: 34),
        EdgeInsets.only(left: 20, right: 64, bottom: 34),
        EdgeInsets.only(bottom: 34),
      ]) {
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(466, 800),
              padding: padding,
              viewPadding: padding,
            ),
            child: Scaffold(
              body: MSXMainTradeLayout(
                child: Column(
                  key: const ValueKey('trade-content'),
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const ValueKey('fee'),
                        onPressed: () => feeTaps++,
                        child: const Text('资金费率'),
                      ),
                    ),
                    MSXFuturesOrderLayout(
                      preference: preference,
                      formBuilder: (width, _) {
                        reportedWidths['form'] = width;
                        return SizedBox(
                          key: const ValueKey('form'),
                          width: width,
                          height: 40,
                        );
                      },
                      bookBuilder: (width, _) {
                        reportedWidths['book'] = width;
                        return SizedBox(
                          key: const ValueKey('book'),
                          width: width,
                          height: 40,
                        );
                      },
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: MSXHomeNavBarWidget(
                tabs: tabs,
                currentIndex: 0,
                onTap: (_) {},
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final content =
            tester.getRect(find.byKey(const ValueKey('trade-content')));
        expect(content.left, padding.left);
        expect(content.right, 466 - padding.right);
        final fee = tester.getRect(find.byKey(const ValueKey('fee')));
        expect(fee.right, content.right);
        await tester.tap(find.byKey(const ValueKey('fee')));

        // 宽度必须与真正得到的面板约束一致，不能仍向滑杆等子组件传入全屏宽度。
        for (final layout in [0, 1]) {
          preference.value = layout;
          await tester.pump();
          final form = tester.getRect(find.byKey(const ValueKey('form')));
          final book = tester.getRect(find.byKey(const ValueKey('book')));
          final leftSpacing = padding.left > 0 ? 8.0 : 16.0;
          final rightSpacing = padding.right > 0 ? 8.0 : 16.0;
          final width = content.width - leftSpacing - rightSpacing - 16;
          expect(form.width, closeTo(width * 35 / 57, 0.001));
          expect(book.width, closeTo(width * 22 / 57, 0.001));
          expect(reportedWidths['form'], closeTo(form.width, 0.001));
          expect(reportedWidths['book'], closeTo(book.width, 0.001));
          expect(layout == 0 ? form.left : book.left,
              closeTo(content.left + leftSpacing, 0.001));
          expect(layout == 0 ? book.right : form.right,
              closeTo(content.right - rightSpacing, 0.001));
        }
        final nav = tester.getRect(find.byType(MSXHomeNavBarWidget));
        expect(nav.width, 466);
        expect(nav.height, 86);
        final lastTab = tester.getRect(find.byType(MSXHomeTabWidget).last);
        expect(lastTab.right, 466);
        expect(tester.takeException(), isNull);
      }
      expect(feeTaps, 4);
    });
  }
}
