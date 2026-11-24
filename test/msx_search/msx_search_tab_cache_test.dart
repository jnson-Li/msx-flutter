import 'dart:async';
import 'package:msx/msx_apis/msx_spot_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_repository.dart';
import 'dart:ffi';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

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
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_page.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_result_widgets.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_unified_search.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_biz/msx_main/msx_search/msx_search_empty_state.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  final loading = find.byType(MSXLogoLoadingIndicator, skipOffstage: false);
  setUpAll(() async {
    MMKVPluginPlatform.instance = _SearchHistoryStorage();
    await MSXMMKVUtil.initialize(rootDir: 'search-tab-cache-test');
  });
  setUp(Lokalise.initMock);

  testWidgets('全部已加载后切 RWA、麦点和全部，首帧就显示缓存且不再请求', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    await _search(tester, 'apple');
    expect(loading, findsWidgets);
    page.requests.single.result.complete({
      ..._allResults('缓存文章'),
      'spot_rwa': [
        {'symbol': 'aapl_usdt'}
      ],
    });
    await tester.pumpAndSettle();

    final mappingCount = page.viewModal.mappingCount;
    final gate = Completer<void>();
    page.viewModal.mappingGate = gate.future;
    addTearDown(() => gate.complete());
    for (final index in [1, 4, 0, 1, 0]) {
      // 逐帧检查切换过程，不能只在动画结束后断言 loading 消失。
      await _switchTab(tester, index);
      expect(loading, findsNothing);
      expect(_layoutShowsLoading(tester), isFalse);
      await tester.pump(const Duration(milliseconds: 16));
      expect(loading, findsNothing);
      expect(_layoutShowsLoading(tester), isFalse);
      await tester.pumpAndSettle();
      if (index == 1) {
        final row = tester.widget<MSXSearchMarketResultRow>(
            find.byType(MSXSearchMarketResultRow));
        expect(row.item.symbol, 'aapl_usdt');
        expect(row.item.price, '200.00');
      } else {
        expect(find.text('缓存文章'), findsOneWidget);
      }
      expect(page.requests, hasLength(1));
      expect(page.viewModal.mappingCount, mappingCount);
    }
  });

  testWidgets('未缓存分类显示 loading，已缓存空分类不重复请求', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    await _search(tester, 'first');
    page.requests.single.result.complete(_allResults('旧文章'));
    await tester.pumpAndSettle();
    await _switchTab(tester, 1);
    await tester.pumpAndSettle();

    // 在 RWA 分类输入新词，只加载此分类；其余分类仍未缓存。
    await _search(tester, 'second');
    expect(page.requests.last.tab, 'spot_rwa');
    expect(loading, findsWidgets);
    page.requests.last.result.complete({});
    await tester.pumpAndSettle();
    expect(find.byType(MSXSearchEmptyState), findsWidgets);

    await _switchTab(tester, 4);
    await tester.pump(const Duration(milliseconds: 350));
    expect(page.requests.last.tab, 'mpoint');
    expect(loading, findsWidgets);
    page.requests.last.result.complete({
      'mpoint': [
        {'title': '新文章'}
      ]
    });
    await tester.pumpAndSettle();
    expect(find.text('新文章'), findsOneWidget);
    final count = page.requests.length;

    await _switchTab(tester, 1);
    expect(loading, findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(MSXSearchEmptyState), findsWidgets);
    await _switchTab(tester, 4);
    expect(loading, findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('新文章'), findsOneWidget);
    expect(page.requests, hasLength(count));
  });

  testWidgets('未缓存请求期间切回缓存立即显示，迟到结果不打断当前 Tab', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    await _search(tester, 'first');
    page.requests.single.result.complete(_allResults('旧文章'));
    await tester.pumpAndSettle();
    await _switchTab(tester, 4);
    await tester.pumpAndSettle();
    await _search(tester, 'apple');
    page.requests.last.result.complete({
      'mpoint': [
        {'title': '缓存文章'}
      ]
    });
    await tester.pumpAndSettle();

    await _switchTab(tester, 0);
    await tester.pump(const Duration(milliseconds: 350));
    expect(loading, findsWidgets);
    expect(page.requests.last.tab, 'all');
    final pending = page.requests.last;
    await _switchTab(tester, 4);
    // 未完成请求的来源页仍可随切换动画退场，但目标缓存页必须保留文章。
    final layout = tester
        .widget<MSXSearchResultsLayout>(find.byType(MSXSearchResultsLayout));
    expect(layout.pages[4], isA<MSXSearchArticleList>());
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(find.text('缓存文章'), findsOneWidget);

    pending.result.complete(_allResults('迟到文章'));
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(find.text('缓存文章'), findsOneWidget);
    expect(page.requests, hasLength(3));
  });

  testWidgets('请求失败可重试，切回已有缓存不保留错误态', (tester) async {
    final page = _TestSearchPage();
    await _openSearch(tester, page);
    await _search(tester, 'apple');
    page.requests.single.result.complete(_allResults('缓存文章'));
    await tester.pumpAndSettle();
    await _switchTab(tester, 1);
    await tester.pumpAndSettle();
    await _search(tester, 'new');
    page.requests.last.result.complete({});
    await tester.pumpAndSettle();
    await _switchTab(tester, 4);
    page.requests.last.result.completeError(StateError('mock search failure'));
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(find.byType(TextButton), findsOneWidget);
    await _switchTab(tester, 1);
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(MSXSearchEmptyState), findsWidgets);

    await _switchTab(tester, 4);
    await tester.pump(const Duration(milliseconds: 350));
    expect(loading, findsWidgets);
    page.requests.last.result.completeError(StateError('mock retry failure'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(loading, findsWidgets);
    page.requests.last.result.complete({
      'mpoint': [
        {'title': '重试成功'}
      ]
    });
    await tester.pumpAndSettle();
    expect(find.text('重试成功'), findsOneWidget);
    await _switchTab(tester, 1);
    expect(loading, findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(TextButton), findsNothing);
  });
}

Map<String, dynamic> _allResults(String title) => {
      'mpoint': [
        {'title': title}
      ],
    };

Future<void> _search(WidgetTester tester, String keyword) async {
  await tester.enterText(find.byType(TextField), keyword);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

bool _layoutShowsLoading(WidgetTester tester) => tester
    .widget<MSXSearchResultsLayout>(find.byType(MSXSearchResultsLayout))
    .pages
    .any((page) => page is Center && page.child is MSXLogoLoadingIndicator);

Future<void> _switchTab(WidgetTester tester, int index) async {
  final tab = find.byKey(ValueKey('search-result-tab-$index'));
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

class _SearchRequest {
  _SearchRequest(this.keyword, this.tab);
  final String keyword;
  final String tab;
  final result = Completer<Map<String, dynamic>>();
}

// 挂载真实搜索页及生命周期观察器，仅隔离搜索、详情请求和行情订阅。
Future<void> _openSearch(WidgetTester tester, _TestSearchPage page) async {
  final router = GoRouter(
    initialLocation: '/search',
    observers: [LifecycleObserver()],
    routes: [
      GoRoute(
        path: '/search',
        builder: (_, __) => page,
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
}

class _TestSearchPage extends MSXSearchPage {
  _TestSearchPage();

  final requests = <_SearchRequest>[];
  final viewModal = _TestSearchViewModal();

  @override
  MSXSearchPageState createState() => _TestSearchPageState();
}

class _TestSearchPageState extends MSXSearchPageState {
  @override
  MSXSearchPageViewModal createSearchViewModal() =>
      (widget as _TestSearchPage).viewModal;

  @override
  MSXUnifiedSearchRepository createUnifiedSearchRepository() =>
      MSXUnifiedSearchRepository(
          get: ({required path, required queryParameters}) {
        expect(path, '/ex/search/public/search');
        final request = _SearchRequest(queryParameters['keyword'] as String,
            queryParameters['tab'] as String);
        (widget as _TestSearchPage).requests.add(request);
        return request.result.future;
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

// 模拟整理结果时等待收藏等异步依赖，让首帧检查能捕获缓存切换的 loading。
class _TestSearchViewModal extends MSXSearchPageViewModal {
  _TestSearchViewModal() : super(MSXSearchRepository(), MSXSpotApiRepository());
  Future<void>? mappingGate;
  int mappingCount = 0;

  @override
  Future<List<MSXSearchItemUiData>> unifiedItems(
      String category, List<Map<String, dynamic>> rows,
      {required Set<String> favorites,
      bool useRwaCurrencyCache = false}) async {
    mappingCount++;
    await mappingGate;
    // RWA 行保留真实组件展示，隔离币种目录与收藏接口，不访问外部服务。
    if (category == 'spot_rwa' && rows.isNotEmpty) {
      return [
        MSXSearchItemUiData(
          MSXKlineMarketType.stock,
          rows.single['symbol'] as String,
          'AAPL/USDT',
          '200.00',
          null,
          '0',
          false,
          false,
          false,
          0,
          'Apple',
          null,
          null,
          null,
        )
      ];
    }
    return super.unifiedItems(category, rows,
        favorites: favorites, useRwaCurrencyCache: useRwaCurrencyCache);
  }
}
