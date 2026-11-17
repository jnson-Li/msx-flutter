import 'dart:ffi';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_result_widgets.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_unified_search.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_watch_controller.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/msx_news_point/views/msx_news_point_detail_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  final articleRow = find.byType(MSXSearchArticleRow);
  late List<int> detailRequests;

  setUpAll(() async {
    MMKVPluginPlatform.instance = _SearchHistoryStorage();
    await MSXMMKVUtil.initialize(rootDir: 'search-news-point-test');
  });

  setUp(() async {
    await Lokalise.initMock();
    detailRequests = [];
    MSXNewsPointRepository.debugDefaultRequestExecutor =
        ({required path, data, apiErrorHandler}) async {
      if (path == MSXNewsPointRepository.articleDetailPath) {
        final id = (data as Map)['id'] as int;
        detailRequests.add(id);
        return {'id': id, 'title': '麦点文章详情 $id'};
      }
      expect(path, MSXNewsPointRepository.relatedArticlesPath);
      return {'articles': []};
    };
  });

  tearDown(() => MSXNewsPointRepository.debugDefaultRequestExecutor = null);

  for (final useCategory in [false, true]) {
    testWidgets(
      useCategory ? '麦点分类按结果 ID 打开详情' : '全部预览按结果 ID 打开详情，返回时不弹键盘',
      (tester) async {
        final router = await _openSearch(tester, articleId: 1);
        if (useCategory) {
          final category = find.byKey(const ValueKey('search-result-tab-4'));
          await tester.ensureVisible(category);
          await tester.tap(category);
          await tester.pumpAndSettle();
        }
        expect(articleRow, findsOneWidget);
        await tester.tap(articleRow);
        await tester.pumpAndSettle();

        final page = tester.widget<MSXNewsPointDetailPage>(
          find.byType(MSXNewsPointDetailPage),
        );
        expect(page.articleId, 1);
        expect(detailRequests, [1]);
        expect(find.text('麦点文章详情 1'), findsOneWidget);

        router.pop();
        await tester.pumpAndSettle();
        expect(articleRow, findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
      },
    );
  }

  testWidgets('麦点 ID 缺失时留在搜索结果页', (tester) async {
    await _openSearch(tester);
    await tester.tap(articleRow);
    await tester.pumpAndSettle();
    expect(articleRow, findsOneWidget);
    expect(find.byType(MSXNewsPointDetailPage), findsNothing);
    expect(detailRequests, isEmpty);
  });
}

Future<GoRouter> _openSearch(WidgetTester tester, {int? articleId}) async {
  final detailRoute = MSXNewsPointRouters.routersList.firstWhere(
    (route) => route.path == MSXNewsPointRouters.newsPointDetailPath,
  );
  final router = GoRouter(
    initialLocation: MSXWalletMainRouters.homeSearchPagePath,
    observers: [LifecycleObserver()],
    routes: [
      GoRoute(
        path: MSXWalletMainRouters.homeSearchPagePath,
        builder: (_, __) => _TestSearchPage(articleId: articleId),
      ),
      GoRoute(
        path: detailRoute.path,
        builder: (context, state) {
          // 由生产路由解析文章 ID，详情页仅替换会访问外部服务的收藏仓库。
          final detail =
              detailRoute.builder!(context, state) as MSXNewsPointDetailPage;
          return MSXNewsPointDetailPage(
            articleId: detail.articleId,
            watchStore: _EmptyWatchStore(),
          );
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '麦点');
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  return router;
}

class _TestSearchPage extends MSXSearchPage {
  const _TestSearchPage({this.articleId});

  final int? articleId;

  @override
  MSXSearchPageState createState() => _TestSearchPageState();
}

class _TestSearchPageState extends MSXSearchPageState {
  @override
  MSXUnifiedSearchRepository createUnifiedSearchRepository() =>
      MSXUnifiedSearchRepository(
          get: ({required path, required queryParameters}) async {
        expect(path, '/ex/search/public/search');
        expect(queryParameters['keyword'], '麦点');
        final articleId = (widget as _TestSearchPage).articleId;
        return {
          'mpoint': [
            {
              if (articleId != null) 'id': articleId,
              'title': '麦点标题',
              'abstract': '摘要',
              'alias': 'example',
              'className': 'Markets',
              'publishTime': 1728800000000,
            }
          ],
        };
      });

  @override
  Future<List<MSXSearchItemUiData>> loadHotSearchItems() async => [];

  @override
  void loadOtherInitialData() {}

  @override
  void stopWsFollow() {}

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event != LifecycleEvent.visible) super.onLifecycleEvent(event);
  }
}

class _SearchHistoryStorage extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, __, ___, ____) => 1;
}

class _EmptyWatchStore implements MSXNewsPointWatchStore {
  @override
  MSXNewsPointCoinType get coinType => MSXNewsPointCoinType.usStockSpot;

  @override
  String get eventPage => 'rwaSpotList';

  @override
  Future<List<String>> symbols() async => [];

  @override
  Future<void> add(String symbol) async {}

  @override
  Future<void> remove(String symbol) async {}

  @override
  void notifyChanged() {}
}
