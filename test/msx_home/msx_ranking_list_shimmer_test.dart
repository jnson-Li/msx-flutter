import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_title_view.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('骨架名称贴左，最新价和涨跌幅贴右，与表头同一条边', (tester) async {
    await _mount(tester, dark: false);

    final title = Lt.of(tester.element(find.byType(MSXRankingListTitleView)));
    final name = tester.getRect(find.text('******').first);
    final price = tester.getRect(find.text('*****').first);
    final change = tester.getRect(find.text('****').first);
    final nameHeader = tester.getRect(find.text(title.qutoa_symbol_name));
    final priceHeader = tester.getRect(find.text(title.last_price));
    final changeHeader =
        tester.getRect(find.text(title.futures_sliderSortViewChange));

    expect(find.text('******'), findsNWidgets(8));
    expect(name.left, closeTo(nameHeader.left, 0.5));
    expect(price.right, closeTo(priceHeader.right, 0.5));
    expect(change.right, closeTo(changeHeader.right, 0.5));
    // 最新价右缘和涨跌幅列之间留 16，涨跌幅列宽 76，和表头一致。
    expect(change.right - price.right, closeTo(16 + 76, 0.5));
    expect(name.right, lessThan(price.left));

    await _unmount(tester);
  });

  for (final dark in [false, true]) {
    testWidgets('骨架底色跟首页背景走，${dark ? '暗色' : '亮色'}不使用对比色块', (tester) async {
      await _mount(tester, dark: dark);

      final colors =
          tester.element(find.byType(MSXRankingListShimmer)).cvColors();
      for (final placeholder in ['******', '*****', '****']) {
        expect(
          _boneColor(tester, find.text(placeholder).first),
          colors.whiteBlack,
        );
      }
      if (dark) {
        expect(colors.whiteBlack, isNot(colors.bgSecondTwo));
      }

      await _unmount(tester);
    });
  }
}

Future<void> _mount(WidgetTester tester, {required bool dark}) async {
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: child!,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              MSXRankingListTitleView(),
              MSXRankingListShimmer(),
            ],
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

/// 骨条外层容器的填充色。最近的 ColoredBox 就是 intoShimmer 写下的底色。
Color _boneColor(WidgetTester tester, Finder bone) {
  final element = tester.element(bone);
  Color? color;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is ColoredBox) {
      color = widget.color;
      return false;
    }
    return true;
  });
  expect(color, isNotNull);
  return color!;
}
