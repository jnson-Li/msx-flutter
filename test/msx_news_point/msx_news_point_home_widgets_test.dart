import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_news_point/views/msx_news_point_page.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_article_card.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_category_panel.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_cover_image.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_hero_carousel.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_meta_line.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_section_view.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_text_group.dart';
import 'package:msx/msx_apis/msx_news_point/mock/msx_news_point_mock_data.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_banner_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_widgets/msx_carousel.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'news_point_test_utils.dart';

MSXNewsPointSection _section({
  required MSXNewsPointDisplayStyle style,
  int count = 6,
  MSXNewsPointMetaKind metaKind = MSXNewsPointMetaKind.source,
  int maxItems = MSXNewsPointSectionConfig.defaultMaxItems,
}) {
  return MSXNewsPointSection(
    title: 'Section',
    classKey: 'k1',
    config: MSXNewsPointSectionConfig(
      displayStyle: style,
      maxItems: maxItems,
      metaKind: metaKind,
    ),
    articleList: [
      for (var i = 1; i <= count; i++)
        MSXNewsPointArticleItem(
          articleId: i,
          title: 'Title $i',
          abstractText: 'Abstract $i',
          source: 'MyStonks',
          quarterText: 'Q$i 2025',
        ),
    ],
  );
}

void main() {
  setUp(() async => Lokalise.initMock());

  group('MSXNewsPointSectionView', () {
    testWidgets('text group trims to max items and shows More when provided',
        (tester) async {
      var moreTapped = false;
      MSXNewsPointArticleItem? tapped;
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(SingleChildScrollView(
            child: MSXNewsPointSectionView(
              section: _section(
                style: MSXNewsPointDisplayStyle.textGroup,
                metaKind: MSXNewsPointMetaKind.quarter,
                maxItems: MSXNewsPointSectionConfig.textGroupMaxItems,
              ),
              onItemTap: (item) => tapped = item,
              onMore: () => moreTapped = true,
            ),
          )));

      expect(find.byType(MSXNewsPointTextGroup), findsOneWidget);
      expect(find.text('Title 5'), findsOneWidget);
      expect(find.text('Title 6'), findsNothing);
      expect(find.text('Q2 2025'), findsOneWidget);

      await tester.tap(find.text('More'));
      expect(moreTapped, isTrue);
      await tester.tap(find.text('Title 2'));
      expect(tapped?.articleId, 2);
    });

    testWidgets('vertical cards show 3 items and hide More without callback',
        (tester) async {
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(SingleChildScrollView(
            child: MSXNewsPointSectionView(
              section: _section(style: MSXNewsPointDisplayStyle.vertical),
              onItemTap: (_) {},
            ),
          )));

      expect(find.byType(MSXNewsPointArticleCard), findsNWidgets(3));
      expect(find.text('More'), findsNothing);
      final title = tester.widget<Text>(find.text('Title 1'));
      expect(title.maxLines, 1);
    });
  });

  group('msxNewsPointMetaText', () {
    testWidgets('joins available parts and skips missing ones', (tester) async {
      late BuildContext context;
      await pumpNewsPointApp(tester, wrapNewsPointTestApp(Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })));

      const withPeriod = MSXNewsPointArticleItem(
          articleId: 1,
          title: 'T',
          source: 'Weekly Review',
          periodText: '08.03-08.07');
      expect(
          msxNewsPointMetaText(
              context, withPeriod, MSXNewsPointMetaKind.period),
          'Weekly Review · 08.03-08.07');

      const noSource =
          MSXNewsPointArticleItem(articleId: 1, title: 'T', periodText: 'P');
      expect(
          msxNewsPointMetaText(context, noSource, MSXNewsPointMetaKind.period),
          'P');

      // 无时间且无来源时整行为空，由 MetaLine 隐藏
      const empty = MSXNewsPointArticleItem(articleId: 1, title: 'T');
      expect(msxNewsPointMetaText(context, empty, MSXNewsPointMetaKind.source),
          '');
    });
  });

  group('MSXNewsPointCategoryRoute', () {
    final classifies = [
      MSXNewsPointClassify.aggregate,
      const MSXNewsPointClassify(classKey: 'k1', name: 'Market News'),
      const MSXNewsPointClassify(classKey: 'k2', name: 'Pre-IPO Updates'),
    ];

    Future<List<String?>> openAndCollect(
        WidgetTester tester, Future<void> Function() action) async {
      final results = <String?>[];
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                results.add(await Navigator.of(context).push<String>(
                    MSXNewsPointCategoryRoute(
                        top: 100, classifies: classifies, currentKey: '')));
              },
              child: const Text('open'),
            ),
          )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await action();
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('aggregate uses localized name and tap returns class key',
        (tester) async {
      final results = await openAndCollect(tester, () async {
        // 聚合分类名称出现在标题行与列表首项
        expect(find.text('Mpoint'), findsNWidgets(2));
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        await tester.tap(find.text('Pre-IPO Updates'));
      });
      expect(results, ['k2']);
    });

    testWidgets('close button returns null', (tester) async {
      final results = await openAndCollect(tester, () async {
        await tester.tap(find.byIcon(Icons.close));
      });
      expect(results, [null]);
    });

    testWidgets('panel fills from top offset to the bottom of the screen',
        (tester) async {
      await openAndCollect(tester, () async {
        final panelSize = tester.getSize(find
            .ancestor(of: find.text('Market News'),
                matching: find.byType(Material))
            .first);
        // 测试窗口 800x600，top=100：面板应铺满剩余的 500 高度并占满全宽
        expect(panelSize.height, 500);
        expect(panelSize.width, 800);
      });
    });
  });

  group('MSXNewsPointHeroCarousel', () {
    testWidgets('pure image banner taps through without text overlay',
        (tester) async {
      MSXNewsPointBanner? tapped;
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointHeroCarousel(
            banners: const [MSXNewsPointBanner(id: 1, title: 'RWA')],
            onTap: (banner) => tapped = banner,
          )));
      // 单张 Banner 不显示指示器
      expect(find.byType(MSXCarousel), findsNothing);
      // 纯图片展示：不叠加标题文本
      expect(find.text('RWA'), findsNothing);
      expect(find.byType(MSXNewsPointCoverImage), findsOneWidget);

      await tester.tap(find.byType(MSXNewsPointCoverImage));
      expect(tapped?.id, 1);
    });

    testWidgets('multiple banners show loop carousel and indicator',
        (tester) async {
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointHeroCarousel(
            banners: const [
              MSXNewsPointBanner(id: 1, title: 'A'),
              MSXNewsPointBanner(id: 2, title: 'B'),
            ],
            onTap: (_) {},
          )));
      expect(find.byType(MSXCarousel), findsOneWidget);
      expect(find.byType(CarouselSlider), findsOneWidget);

      final slider =
          tester.widget<CarouselSlider>(find.byType(CarouselSlider));
      expect(slider.options.enableInfiniteScroll, isTrue);
      expect(slider.options.autoPlay, isTrue);

      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(
              MSXNewsPointHeroCarousel(banners: const [], onTap: (_) {})));
      expect(find.byType(CarouselSlider), findsNothing);
    });
  });

  group('MSXNewsPointPage with mock data', () {
    testWidgets('renders aggregate sections and switches classify',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final mockRepo = MSXNewsPointRepository(
        requestExecutor: MSXNewsPointMockData.execute,
      );
      await pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(MSXNewsPointPage(
            quoteSource: FakeQuoteSource(),
            repository: mockRepo,
          )));
      // mock 接口带 350ms 延迟；跑马灯持续滚动，不能用 pumpAndSettle
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text('Featured Insights'), findsOneWidget);
      // 下拉刷新与 App 首页一致，使用 SmartRefresher
      expect(find.byType(SmartRefresher), findsOneWidget);
      // 跑马灯按 mock 标的（hot_us 结构）渲染，轮询未返回时展示接口自带快照
      expect(find.text('GOOGL'), findsWidgets);
      expect(find.text('+185.25'), findsWidgets);
      expect(find.text('Pre-IPO Updates'), findsOneWidget);
      // Banner 纯图片轮播展示
      expect(find.byType(MSXNewsPointHeroCarousel), findsOneWidget);

      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Market News').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));

      // 单类目模式只展示所选分类 1 个区块，分类行同步显示当前分类名
      expect(find.text('Featured Insights'), findsNothing);
      expect(find.text('Earnings & Events'), findsNothing);
      expect(find.text('Market News'), findsNWidgets(2));
    });
  });
}
