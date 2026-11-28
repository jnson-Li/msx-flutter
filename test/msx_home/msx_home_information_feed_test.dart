import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_container_list_widget.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_information_feed.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_announcement_repository.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_apis/msx_news_point/mock/msx_news_point_mock_data.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_category_bar.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_hero_carousel.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_ticker_bar.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_section_view.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  setUpAll(() async => Lokalise.initMock());

  test('较早的麦点请求不能覆盖较新的刷新结果', () async {
    final first = Completer<List<MSXNewsPointArticleItem>>();
    final second = Completer<List<MSXNewsPointArticleItem>>();
    var calls = 0;
    final controller = MSXHomeInformationController(
      loadNews: () => calls++ == 0 ? first.future : second.future,
    );
    final old = controller.refresh();
    final latest = controller.refresh();
    second.complete([const MSXNewsPointArticleItem(articleId: 2, title: '新')]);
    await latest;
    first.complete([const MSXNewsPointArticleItem(articleId: 1, title: '旧')]);
    await old;
    expect(controller.articles.single.title, '新');
    controller.dispose();
  });

  test('公告使用 Web 分类和文章接口，切换分类时旧结果不能覆盖', () async {
    final first = Completer<dynamic>();
    final second = Completer<dynamic>();
    final calls = <Map<String, dynamic>>[];
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      calls.add({'path': path, ...data});
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'},
            {'id': 7, 'name': '上币公告', 'urlSlug': 'listing'},
          ]
        };
      }
      return data['categoryId'] == 6 ? first.future : second.future;
    });
    final controller = MSXHomeInformationController(announcements: repository);
    final old = controller.loadAnnouncements();
    await Future<void>.delayed(Duration.zero);
    final latest =
        controller.loadAnnouncements(target: controller.categories[1]);
    second.complete({
      'list': [
        {'uniqueId': 'b', 'title': '新公告', 'urlSlug': 'new', 'publishTime': 123}
      ]
    });
    await latest;
    first.complete({
      'list': [
        {'uniqueId': 'a', 'title': '旧公告'}
      ]
    });
    await old;
    expect(controller.category?.id, 7);
    expect(controller.notices.single.title, '新公告');
    expect(calls[1]['contentType'], 2);
    expect(calls[1]['pageIndex'], 1);
    expect(calls[1]['pageSize'], 10);
    controller.dispose();
  });

  test('切回已加载分类先展示缓存再静默刷新，不进入全屏 loading', () async {
    final refresh = Completer<dynamic>();
    var articleCalls = 0;
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'},
            {'id': 7, 'name': '上币公告', 'urlSlug': 'listing'},
          ]
        };
      }
      articleCalls++;
      if (data['categoryId'] == 6) {
        if (articleCalls == 1) {
          return {
            'list': [
              {'uniqueId': 'a1', 'title': '活动旧文', 'urlSlug': 'a1'}
            ]
          };
        }
        return refresh.future;
      }
      return {
        'list': [
          {'uniqueId': 'b1', 'title': '上币公告文', 'urlSlug': 'b1'}
        ]
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    expect(controller.notices.single.title, '活动旧文');
    await controller.loadAnnouncements(target: controller.categories[1]);
    expect(controller.notices.single.title, '上币公告文');

    // 切回活动公告：应立刻回填缓存，且不置 noticeLoading。
    final silent =
        controller.loadAnnouncements(target: controller.categories[0]);
    expect(controller.category?.id, 6);
    expect(controller.notices.single.title, '活动旧文');
    expect(controller.noticeLoading, isFalse);

    refresh.complete({
      'list': [
        {'uniqueId': 'a2', 'title': '活动新文', 'urlSlug': 'a2'}
      ]
    });
    await silent;
    expect(controller.notices.single.title, '活动新文');
    expect(controller.noticeLoading, isFalse);
    controller.dispose();
  });

  testWidgets('横滑预览已缓存分类时展示缓存列表，不显示 loading', (tester) async {
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'},
            {'id': 7, 'name': '上币公告', 'urlSlug': 'listing'},
          ]
        };
      }
      return {
        'list': [
          {
            'uniqueId': '${data['categoryId']}',
            'title': '分类${data['categoryId']}正文',
            'urlSlug': '${data['categoryId']}',
          }
        ]
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    addTearDown(controller.dispose);
    await controller.loadAnnouncements();
    await controller.loadAnnouncements(target: controller.categories[1]);
    await controller.loadAnnouncements(target: controller.categories[0]);

    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXHomeInformationBody(
          controller: controller,
          pageIndex: 0,
          previewCategory: controller.categories[1],
          showCategoryTabs: false,
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('分类7正文'), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);

    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXHomeInformationBody(
          controller: controller,
          pageIndex: 0,
          previewCategory: const MSXHomeAnnouncementCategory(
            id: 99,
            name: '未加载',
            slug: 'miss',
          ),
          showCategoryTabs: false,
        ),
      ),
    ));
    await tester.pump();
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
  });

  test('静默刷新失败时保留缓存列表，不标记失败', () async {
    var articleCalls = 0;
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'},
            {'id': 7, 'name': '上币公告', 'urlSlug': 'listing'},
          ]
        };
      }
      articleCalls++;
      if (data['categoryId'] == 6 && articleCalls > 1) {
        throw StateError('offline');
      }
      return {
        'list': [
          {
            'uniqueId': '${data['categoryId']}',
            'title': '分类${data['categoryId']}',
            'urlSlug': '${data['categoryId']}',
          }
        ]
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    await controller.loadAnnouncements(target: controller.categories[1]);
    await controller.loadAnnouncements(target: controller.categories[0]);
    expect(controller.notices.single.title, '分类6');
    expect(controller.noticeFailed, isFalse);
    expect(controller.noticeLoading, isFalse);
    controller.dispose();
  });

  test('公告支持分页，末页不会重复请求', () async {
    final pages = <int>[];
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'}
          ]
        };
      }
      final page = data['pageIndex'] as int;
      pages.add(page);
      return {
        'list': List.generate(
            page == 1 ? 10 : 1,
            (index) => {
                  'uniqueId': '$page-$index',
                  'title': '公告$page-$index',
                  'urlSlug': 'item-$page-$index',
                })
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    expect(controller.hasMoreNotices, isTrue);
    await controller.loadMoreAnnouncements();
    expect(controller.notices.length, 11);
    expect(controller.hasMoreNotices, isFalse);
    await controller.loadMoreAnnouncements();
    expect(pages, [1, 2]);
    controller.dispose();
  });

  test('切换语言时丢弃旧请求，分类失效时回退且刷新当前麦点', () async {
    var language = 'cn';
    final oldCategories = Completer<dynamic>();
    final oldNews = Completer<List<MSXNewsPointArticleItem>>();
    final repository = MSXHomeAnnouncementRepository(post: (path, data) {
      if (path.endsWith('announce-category/list')) {
        return language == 'cn'
            ? oldCategories.future
            : Future.value({
                'list': [
                  {'id': 6, 'name': 'Activity', 'urlSlug': 'activity'}
                ]
              });
      }
      return Future.value({
        'list': [
          {'uniqueId': 'new', 'title': 'English notice', 'urlSlug': 'new'}
        ]
      });
    });
    final controller = MSXHomeInformationController(
      announcements: repository,
      loadNews: () => language == 'cn'
          ? oldNews.future
          : Future.value([
              const MSXNewsPointArticleItem(articleId: 2, title: 'English news')
            ]),
    );
    controller.category =
        const MSXHomeAnnouncementCategory(id: 7, name: '上币公告', slug: 'listing');
    controller.selected = 1;
    final oldAnnouncement = controller.loadAnnouncements();
    final oldNewsRequest = controller.refresh();
    language = 'en';
    controller.reloadForLanguage();
    await Future<void>.delayed(Duration.zero);
    expect(controller.category?.id, 6);
    expect(controller.categories.single.name, 'Activity');
    expect(controller.notices.single.title, 'English notice');
    expect(controller.newsRevision, 1);
    expect(controller.articles, isEmpty);
    oldCategories.complete({
      'list': [
        {'id': 7, 'name': '上币公告', 'urlSlug': 'listing'}
      ]
    });
    oldNews.complete(
        [const MSXNewsPointArticleItem(articleId: 1, title: '中文旧资讯')]);
    await oldAnnouncement;
    await oldNewsRequest;
    expect(controller.categories.single.name, 'Activity');
    expect(controller.articles, isEmpty);
    controller.dispose();
  });

  testWidgets('公告滚动到底自动加载下一页，重复触底不会重复请求', (tester) async {
    final pages = <int>[];
    final pageTwo = Completer<dynamic>();
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'}
          ]
        };
      }
      final page = data['pageIndex'] as int;
      pages.add(page);
      if (page == 2) return pageTwo.future;
      return {
        'list': List.generate(
            10,
            (i) => {
                  'uniqueId': 'a$i',
                  'title': '公告$i',
                  'urlSlug': 'a$i',
                })
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    final scroll = ScrollController();
    final refreshController = RefreshController();
    final cardsKey = GlobalKey();
    addTearDown(() {
      controller.dispose();
      scroll.dispose();
      refreshController.dispose();
    });
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
          body: MSXHomeInformationDock(
        controller: controller,
        scrollController: scroll,
        cardsKey: cardsKey,
        child: SmartRefresher(
            controller: refreshController,
            scrollController: scroll,
            enablePullUp: false,
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(child: SizedBox(key: cardsKey, height: 200)),
              SliverPersistentHeader(
                  pinned: true, delegate: MSXHomeInformationHeader(controller)),
              MSXHomeInformationContentSliver(controller: controller),
            ])),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.text('更多'), findsNothing);
    expect(pages, [1]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(pages, [1, 2]);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(pages, [1, 2]);
    pageTwo.complete({
      'list': [
        {'uniqueId': 'b', 'title': '第二页公告', 'urlSlug': 'b'}
      ]
    });
    await tester.pumpAndSettle();
    expect(controller.notices.last.title, '第二页公告');
    expect(controller.hasMoreNotices, isFalse);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(pages, [1, 2]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('加载下一页期间切换分类，旧分页结果不会混入新分类', () async {
    final pending = Completer<dynamic>();
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'},
            {'id': 7, 'name': '上币公告', 'urlSlug': 'listing'},
          ]
        };
      }
      if (data['categoryId'] == 7) {
        return {
          'list': [
            {'uniqueId': 'new', 'title': '新分类公告', 'urlSlug': 'new'}
          ]
        };
      }
      if (data['pageIndex'] == 2) return pending.future;
      return {
        'list': List.generate(
            10,
            (i) => {
                  'uniqueId': 'a$i',
                  'title': '原分类$i',
                  'urlSlug': 'a$i',
                })
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    final oldPage = controller.loadMoreAnnouncements();
    await controller.loadAnnouncements(target: controller.categories[1]);
    pending.complete({
      'list': [
        {'uniqueId': 'old', 'title': '过期公告', 'urlSlug': 'old'}
      ]
    });
    await oldPage;
    expect(controller.category?.id, 7);
    expect(controller.notices.single.title, '新分类公告');
    expect(controller.hasMoreNotices, isFalse);
    controller.dispose();
  });

  testWidgets('触底分页失败后不自动反复请求，点击错误提示可重试', (tester) async {
    var pageTwoCalls = 0;
    final failedPage = Completer<dynamic>();
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        return {
          'list': [
            {'id': 6, 'name': '活动公告', 'urlSlug': 'activity'}
          ]
        };
      }
      if (data['pageIndex'] == 2) {
        pageTwoCalls++;
        if (pageTwoCalls == 1) return failedPage.future;
        return {
          'list': [
            {'uniqueId': 'b', 'title': '重试成功', 'urlSlug': 'b'}
          ]
        };
      }
      return {
        'list': List.generate(
            10,
            (i) => {
                  'uniqueId': 'a$i',
                  'title': '公告$i',
                  'urlSlug': 'a$i',
                })
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    final scroll = ScrollController();
    final cardsKey = GlobalKey();
    addTearDown(() {
      controller.dispose();
      scroll.dispose();
    });
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
          body: MSXHomeInformationDock(
        controller: controller,
        scrollController: scroll,
        cardsKey: cardsKey,
        child: CustomScrollView(controller: scroll, slivers: [
          SliverToBoxAdapter(child: SizedBox(key: cardsKey, height: 200)),
          SliverPersistentHeader(
              pinned: true, delegate: MSXHomeInformationHeader(controller)),
          MSXHomeInformationContentSliver(controller: controller),
        ]),
      )),
    ));
    await tester.pumpAndSettle();
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    await tester.pump();
    expect(pageTwoCalls, 1);
    failedPage.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(controller.noticeFailed, isTrue);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(pageTwoCalls, 1);
    expect(find.text('加载失败，点击重试').hitTestable(), findsOneWidget);
    await tester.tap(find.text('加载失败，点击重试'));
    await tester.pumpAndSettle();
    expect(pageTwoCalls, 2);
    expect(controller.notices.last.title, '重试成功');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('切换语言后重新获取分类和公告，并保留选中分类', (tester) async {
    var language = 'cn';
    var categoryRequests = 0;
    final repository = MSXHomeAnnouncementRepository(post: (path, data) async {
      if (path.endsWith('announce-category/list')) {
        categoryRequests++;
        return {
          'list': [
            {
              'id': 6,
              'name': language == 'cn' ? '活动公告' : 'Activity',
              'urlSlug': 'activity'
            },
            {
              'id': 7,
              'name': language == 'cn' ? '上币公告' : 'Listings',
              'urlSlug': 'listing'
            },
          ]
        };
      }
      return {
        'list': [
          {
            'uniqueId': 'one',
            'title': language == 'cn' ? '中文公告' : 'English announcement',
            'urlSlug': 'one'
          }
        ]
      };
    });
    final controller = MSXHomeInformationController(announcements: repository);
    await controller.loadAnnouncements();
    await controller.loadAnnouncements(target: controller.categories[1]);
    final scroll = ScrollController();
    final cardsKey = GlobalKey();
    addTearDown(() {
      controller.dispose();
      scroll.dispose();
    });
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
          body: MSXHomeInformationDock(
        controller: controller,
        scrollController: scroll,
        cardsKey: cardsKey,
        child: CustomScrollView(controller: scroll, slivers: [
          SliverToBoxAdapter(child: SizedBox(key: cardsKey, height: 0)),
          SliverPersistentHeader(
              pinned: true, delegate: MSXHomeInformationHeader(controller)),
          MSXHomeInformationContentSliver(controller: controller),
        ]),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.text('上币公告'), findsOneWidget);
    expect(find.text('中文公告'), findsOneWidget);
    language = 'en';
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pumpAndSettle();
    expect(categoryRequests, 2);
    expect(controller.category?.id, 7);
    expect(find.text('Listings'), findsOneWidget);
    expect(find.text('English announcement'), findsOneWidget);
    expect(find.text('中文公告'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(categoryRequests, 2);
  });

  testWidgets('沉浸式首页点击底部麦点后吸顶标签避开导航栏', (tester) async {
    const navigationInset = 100.0;
    final controller = MSXHomeInformationController(newsRepository:
        MSXNewsPointRepository(
            requestExecutor: ({required path, data, apiErrorHandler}) async {
      return MSXNewsPointMockData.respond(path, data is Map ? data : {},
          now: DateTime.now());
    }));
    final scroll = ScrollController();
    final cardsKey = GlobalKey();
    addTearDown(controller.dispose);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: Stack(children: [
          MSXHomeInformationDock(
            controller: controller,
            scrollController: scroll,
            cardsKey: cardsKey,
            child: CustomScrollView(controller: scroll, slivers: [
              SliverToBoxAdapter(child: SizedBox(key: cardsKey, height: 1000)),
              MSXHomeInformationHeaderSliver(
                controller: controller,
                scrollController: scroll,
                cardsKey: cardsKey,
                topInset: navigationInset,
              ),
              MSXHomeInformationContentSliver(controller: controller),
            ]),
          ),
          const Positioned(top: 0, left: 0, right: 0,
              child: SizedBox(height: navigationInset, key: Key('navigation'))),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    scroll.jumpTo(500);
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(const Key('home_information_header'))).dy,
        closeTo(tester.getBottomLeft(find.byKey(cardsKey)).dy, 0.1));
    expect(tester.getSize(find.byKey(const Key('home_information_header'))).height, 50);
    scroll.jumpTo(0);
    await tester.pump();
    await tester.tap(find.descendant(
        of: find.byKey(const Key('home_information_dock')),
        matching: find.text('麦点')));
    await tester.pumpAndSettle();
    expect(controller.selected, 1);
    expect(tester.getTopLeft(find.text('麦点')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.byKey(const Key('navigation'))).dy));
    expect(scroll.offset, closeTo(1000, 1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('滚动后标签保留顶部间距，切换麦点显示接口文章', (tester) async {
    final paths = <String>[];
    final controller = MSXHomeInformationController(newsRepository:
        MSXNewsPointRepository(
            requestExecutor: ({required path, data, apiErrorHandler}) async {
      paths.add(path);
      return MSXNewsPointMockData.respond(path, data is Map ? data : {},
          now: DateTime.now());
    }));
    addTearDown(controller.dispose);
    final refresh = RefreshController();
    addTearDown(refresh.dispose);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
          body: SmartRefresher(
              controller: refresh,
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                    child: MSX_HomeListView(
                  bottomPadding: 0,
                  cards: [
                    MSXHomeCardModel(
                        id: 'market', type: MSXHomeCardType.marketRanking)
                  ],
                  cardBuilder: (_) => const SizedBox(height: 500),
                )),
                SliverPersistentHeader(
                    pinned: true,
                    delegate: MSXHomeInformationHeader(controller)),
                SliverToBoxAdapter(
                    child: Column(children: [
                  MSXHomeInformationBody(controller: controller),
                  const SizedBox(height: 1000),
                ])),
              ]))),
    ));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.byKey(const Key('home_information_header'))).dy,
        0);
    expect(tester.getTopLeft(find.text('公告')).dy, greaterThanOrEqualTo(12));
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
    await tester.tap(find.text('麦点'));
    await tester.pumpAndSettle();
    expect(find.byType(MSXNewsPointCategoryBar), findsOneWidget);
    expect(find.byType(MSXNewsPointHeroCarousel), findsOneWidget);
    expect(find.byType(MSXNewsPointSectionView), findsWidgets);
    expect(find.byType(MSXNewsPointTickerBar), findsNothing);
    expect(paths, isNot(contains(MSXNewsPointRepository.tickerSymbolsPath)));
    expect(paths, contains(MSXNewsPointRepository.classifyPositionPath));
    final previousLoads = paths
        .where((p) => p == MSXNewsPointRepository.classifyPositionPath)
        .length;
    controller.reloadNewsView();
    await tester.pump();
    await tester.pump();
    expect(
        paths
            .where((p) => p == MSXNewsPointRepository.classifyPositionPath)
            .length,
        previousLoads + 1);
    expect(paths, isNot(contains(MSXNewsPointRepository.tickerSymbolsPath)));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
