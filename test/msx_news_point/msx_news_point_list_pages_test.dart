import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_news_point/mock/msx_news_point_mock_data.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_flash_model.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/views/msx_news_point_flash_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_search_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_section_page.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_flash_item.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_section_header.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'news_point_test_utils.dart';

const String _longSummary =
    'Targa Resources (TRGP) is seeing increased interest from investors and '
    'institutional shareholders, with its stock trading near an all-time high. '
    'Major investors such as Goldman Sachs have recently increased their '
    'holdings, signaling growing market confidence in the midstream energy '
    'company. This is more than just a typical new asset listing.';

MSXNewsPointFlash _flash(String summary) => MSXNewsPointFlash(
      id: 1,
      title: 'SBF Posts on X for the First Time Since March',
      summary: summary,
      ctime: DateTime(2026, 6, 9, 1, 34).millisecondsSinceEpoch,
    );

void main() {
  setUp(() async {
    await Lokalise.initMock();
    // 麦点生产代码只走真实接口；经路由直达创建的页面未注入仓储，这里显式使用 mock 数据
    MSXNewsPointRepository.debugDefaultRequestExecutor =
        MSXNewsPointMockData.execute;
  });
  tearDown(() => MSXNewsPointRepository.debugDefaultRequestExecutor = null);

  group('MSXNewsPointFlashItem', () {
    Widget item(MSXNewsPointFlash flash,
            {bool expanded = false,
            bool isLast = false,
            VoidCallback? onToggle}) =>
        SizedBox(
          width: 375,
          child: MSXNewsPointFlashItem(
            flash: flash,
            isLastInGroup: isLast,
            expanded: expanded,
            onToggle: onToggle ?? () {},
          ),
        );

    testWidgets('short summary hides the expand toggle', (tester) async {
      await pumpNewsPointApp(
          tester, wrapNewsPointTestApp(item(_flash('Short.'))));
      expect(find.text('01:34'), findsOneWidget);
      expect(find.text('Expand'), findsNothing);
    });

    testWidgets('long summary collapses to 3 lines with expand toggle',
        (tester) async {
      var toggled = false;
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(
              item(_flash(_longSummary), onToggle: () => toggled = true)));
      final summary = tester.widget<Text>(find.text(_longSummary));
      expect(summary.maxLines, 3);
      await tester.tap(find.text('Expand'));
      expect(toggled, isTrue);
    });

    testWidgets('expanded state shows the full summary with collapse toggle',
        (tester) async {
      await pumpNewsPointApp(tester,
          wrapNewsPointTestApp(item(_flash(_longSummary), expanded: true)));
      // 接口没有 HTML 正文，展开后显示不截断的完整摘要
      final summary = tester.widget<Text>(find.text(_longSummary));
      expect(summary.maxLines, isNull);
      expect(find.text('Collapse'), findsOneWidget);
    });

    testWidgets('last item in group does not draw the timeline line',
        (tester) async {
      await pumpNewsPointApp(
          tester, wrapNewsPointTestApp(item(_flash('Short.'))));
      expect(find.byType(Positioned), findsNWidgets(2));

      await pumpNewsPointApp(
          tester, wrapNewsPointTestApp(item(_flash('Short.'), isLast: true)));
      expect(find.byType(Positioned), findsOneWidget);
    });
  });

  group('MSXNewsPointRouters', () {
    test('registers home, detail, section, flash and search paths', () {
      final paths = MSXNewsPointRouters.routersList.map((r) => r.path);
      expect(paths, [
        MSXNewsPointRouters.newsPointPath,
        MSXNewsPointRouters.newsPointDetailPath,
        MSXNewsPointRouters.newsPointSectionPath,
        MSXNewsPointRouters.newsPointFlashPath,
        MSXNewsPointRouters.newsPointSearchPath,
      ]);
    });

    Widget routerApp(GoRouter router) => MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        );

    testWidgets('section route uses extra config and falls back without it',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/news_point/section?class_key=%20',
        routes: MSXNewsPointRouters.routersList,
      );
      await tester.pumpWidget(routerApp(router));
      await tester.pump();
      var page = tester.widget<MSXNewsPointSectionPage>(
          find.byType(MSXNewsPointSectionPage));
      expect(page.classKey, '');
      expect(page.config.groupedByDate, isFalse);

      const config = MSXNewsPointSectionConfig(groupedByDate: true);
      router.push(
          '/news_point/section?class_key=${MSXNewsPointMockData.traderKey}',
          extra: config);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      page = tester.widget<MSXNewsPointSectionPage>(
          find.byType(MSXNewsPointSectionPage).last);
      expect(page.classKey, MSXNewsPointMockData.traderKey);
      expect(page.config.groupedByDate, isTrue);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets(
        'home More: featured has no More, market opens flash, others open section',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) =>
                MSXNewsPointPage(quoteSource: FakeQuoteSource()),
          ),
          ...MSXNewsPointRouters.routersList,
        ],
      );
      await tester.pumpWidget(routerApp(router));
      // 等待本地化加载与 mock 接口 350ms 延迟（跑马灯持续动画，不能用 pumpAndSettle）
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      // 精选区块（第一个区块）展示标题但不展示 More
      final featuredHeader =
          find.widgetWithText(MSXNewsPointSectionHeader, 'Featured Insights');
      await tester.dragUntilVisible(
          featuredHeader, find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pump();
      expect(featuredHeader, findsOneWidget);
      expect(
        find.descendant(of: featuredHeader, matching: find.text('More')),
        findsNothing,
      );

      // 市场快讯区块的 More 进入快讯时间流
      final marketMore = find.descendant(
        of: find.widgetWithText(MSXNewsPointSectionHeader, 'Market News'),
        matching: find.text('More'),
      );
      // 区块列表按需构建，先滚动到市场快讯区块再点击 More
      await tester.dragUntilVisible(
          marketMore, find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pump();
      await tester.tap(marketMore);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MSXNewsPointFlashPage), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));

      // 通过页面返回按钮回到首页，与用户操作一致（MSXJCAppBar 使用 SVG 返回图标）
      await tester.tap(find
          .descendant(
              of: find.byType(MSXJCAppBar).last,
              matching: find.byType(SvgPicture))
          .first);
      // 路由转场动画逐帧推进，结束后旧页面才会从树中移除
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(MSXNewsPointFlashPage), findsNothing);
      // Earnings & Events 的 More 进入 Section 列表，并带上日期分组配置
      final earningsMore = find.descendant(
        of: find.widgetWithText(MSXNewsPointSectionHeader, 'Earnings & Events'),
        matching: find.text('More'),
      );
      await tester.dragUntilVisible(
          earningsMore, find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pump();
      await tester.tap(earningsMore);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final section = tester.widget<MSXNewsPointSectionPage>(
          find.byType(MSXNewsPointSectionPage));
      expect(section.classKey, MSXNewsPointMockData.earningsKey);
      expect(section.config.groupedByDate, isTrue);
      await tester.pump(const Duration(milliseconds: 400));
      // 日期分组标题带星期
      expect(find.textContaining(','), findsWidgets);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('home search icon opens search page', (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) =>
                MSXNewsPointPage(quoteSource: FakeQuoteSource()),
          ),
          ...MSXNewsPointRouters.routersList,
        ],
      );
      await tester.pumpWidget(routerApp(router));
      // 等待本地化与首页数据加载，分类行渲染后才有搜索入口
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.tap(find.byIcon(Icons.search));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(MSXNewsPointSearchPage), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
