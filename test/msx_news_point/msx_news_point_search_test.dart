import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_search_controller.dart';
import 'package:msx/msx_news_point/services/msx_news_point_search_history_store.dart';
import 'package:msx/msx_news_point/views/msx_news_point_search_page.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_history_chips.dart';

import 'news_point_test_utils.dart';

class _MemoryStorage implements MSXNewsPointHistoryStorage {
  final Map<String, String> values = {};

  @override
  String? read(String key) => values[key];

  @override
  void write(String key, String value) => values[key] = value;
}

/// 可控的搜索接口：按关键词返回结果，可为指定关键词挂起请求
class _SearchBackend {
  final Map<String, Completer<dynamic>> pending = {};
  final List<Map?> searchRequests = [];
  Object? hotError;
  List<String> hotTitles = const ['🔥USDH Stablecoin Goes Live on Hyperliquid'];

  MSXNewsPointRepository repository() => MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          if (path == MSXNewsPointRepository.hotSearchPath) {
            if (hotError != null) throw hotError!;
            return {
              'list': [
                for (var i = 0; i < hotTitles.length; i++)
                  {'article_id': 900 + i, 'title': hotTitles[i]},
              ]
            };
          }
          final params = data as Map;
          searchRequests.add(params);
          final keyword = params['keyword'] as String;
          final gate = pending[keyword];
          if (gate != null) return gate.future;
          return _results(keyword);
        },
      );

  /// 搜索接口返回 `{suggestions, articles}`，无结果时 articles 为 null
  static Map<String, dynamic> _results(String keyword) => keyword == 'none'
      ? {'suggestions': null, 'articles': null}
      : {
          'suggestions': null,
          'articles': [
            {'id': 1, 'title': 'Result for $keyword'},
          ],
        };
}

void main() {
  group('MSXNewsPointHistoryChips', () {
    setUp(() async => Lokalise.initMock());

    /// 在设计稿内容宽度 358 下挂载最近搜索胶囊
    Future<void> pumpChips(WidgetTester tester, List<String> keywords) =>
        pumpNewsPointApp(
          tester,
          wrapNewsPointTestApp(Align(
            alignment: Alignment.topLeft,
            child: SingleChildScrollView(
              child: SizedBox(
                width: 358,
                child: MSXNewsPointHistoryChips(
                  keywords: keywords,
                  onTap: (_) {},
                ),
              ),
            ),
          )),
        );

    /// 关键词所在胶囊（最近的 Container 祖先）的尺寸与位置
    Finder chipOf(String keyword) => find
        .ancestor(of: find.text(keyword), matching: find.byType(Container))
        .first;

    testWidgets('chip width hugs text instead of stretching', (tester) async {
      await pumpChips(tester, ['oo', '9999']);
      for (final keyword in ['oo', '9999']) {
        final textWidth = tester.getSize(find.text(keyword)).width;
        final chipWidth = tester.getSize(chipOf(keyword)).width;
        // 左右内边距各 12，宽度只由文字决定
        expect(chipWidth, moreOrLessEquals(textWidth + 24, epsilon: 0.5),
            reason: keyword);
        expect(chipWidth, lessThan(80), reason: keyword);
      }
      expect(find.byKey(MSXNewsPointHistoryChips.toggleKey), findsNothing,
          reason: '不超过9条时不展示展开按钮');
    });

    testWidgets('over 9 items collapses to 9 and expands to all items',
        (tester) async {
      final keywords = [for (var i = 0; i < 50; i++) 'KEY$i'];
      await pumpChips(tester, keywords);

      int visibleCount() =>
          keywords.where((k) => find.text(k).evaluate().isNotEmpty).length;

      // 默认展示前 9 条
      expect(visibleCount(), MSXNewsPointHistoryChips.defaultVisibleCount);
      final toggle = find.byKey(MSXNewsPointHistoryChips.toggleKey);
      expect(toggle, findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

      // 点击展开全部 50 条
      await tester.tap(toggle);
      await tester.pump();
      expect(visibleCount(), 50, reason: '展开后展示全部 50 条');
      expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);

      // 再次点击收起回前 9 条
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pump();
      expect(visibleCount(), MSXNewsPointHistoryChips.defaultVisibleCount,
          reason: '收起后恢复展示前 9 条');
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    });
  });

  group('MSXNewsPointSearchController', () {
    late _SearchBackend backend;
    late _MemoryStorage storage;
    late MSXNewsPointSearchController controller;

    setUp(() async {
      backend = _SearchBackend();
      storage = _MemoryStorage();
      controller = MSXNewsPointSearchController(
        repository: backend.repository(),
        historyStore: MSXNewsPointSearchHistoryStore(storage: storage),
      );
      controller.onInit();
      await Future<void>.delayed(Duration.zero);
    });

    test('starts on search home with hot list and no loading', () {
      expect(controller.isSearching, isFalse);
      expect(controller.isLoading.value, isFalse);
      expect(controller.hotArticles.length, 1);
      expect(backend.searchRequests, isEmpty);
    });

    test('submit trims keyword, records history and loads results', () async {
      await controller.submit('  btc ');
      expect(controller.keyword.value, 'btc');
      expect(controller.history, ['btc']);
      // 搜索接口不分页，只传关键词与条数
      expect(backend.searchRequests.single, {'keyword': 'btc', 'size': 20});
      expect(controller.items.single.title, 'Result for btc');
      expect(controller.hasMore.value, isFalse);

      await controller.submit('msx');
      await controller.submit('btc');
      expect(controller.history, ['btc', 'msx'], reason: '去重并置顶');
    });

    test('empty keyword does nothing', () async {
      await controller.submit('   ');
      expect(controller.isSearching, isFalse);
      expect(controller.history, isEmpty);
      expect(backend.searchRequests, isEmpty);
    });

    test('newer keyword result is not overridden by older one', () async {
      backend.pending['slow'] = Completer();
      final slow = controller.submit('slow');
      await controller.submit('fast');
      backend.pending['slow']!.complete({
        'articles': [
          {'id': 2, 'title': 'stale'}
        ],
      });
      await slow;
      expect(controller.keyword.value, 'fast');
      expect(controller.items.single.title, 'Result for fast');
    });

    test('clearing keyword drops in-flight results', () async {
      backend.pending['slow'] = Completer();
      final slow = controller.submit('slow');
      controller.clearKeyword();
      backend.pending['slow']!.complete(_SearchBackend._results('slow'));
      await slow;
      expect(controller.isSearching, isFalse);
      expect(controller.items, isEmpty);
      expect(controller.isLoading.value, isFalse);
    });

    test('clear history empties memory and storage', () async {
      await controller.submit('btc');
      controller.clearHistory();
      expect(controller.history, isEmpty);
      expect(MSXNewsPointSearchHistoryStore(storage: storage).read(), isEmpty);
    });

    test('history persists across controllers', () async {
      await controller.submit('btc');
      final next = MSXNewsPointSearchController(
        repository: backend.repository(),
        historyStore: MSXNewsPointSearchHistoryStore(storage: storage),
      )..onInit();
      expect(next.history, ['btc']);
    });

    test('hot search failure hides hot list without error', () async {
      backend.hotError = Exception('network');
      final failing = MSXNewsPointSearchController(
        repository: backend.repository(),
        historyStore: MSXNewsPointSearchHistoryStore(storage: storage),
      )..onInit();
      await Future<void>.delayed(Duration.zero);
      expect(failing.hotArticles, isEmpty);
      expect(failing.isError.value, isFalse);
    });
  });

  group('MSXNewsPointSearchPage', () {
    setUp(() async => Lokalise.initMock());

    Future<_SearchBackend> pumpPage(WidgetTester tester,
        {List<String> history = const []}) async {
      final backend = _SearchBackend();
      final storage = _MemoryStorage();
      final store = MSXNewsPointSearchHistoryStore(storage: storage);
      for (final keyword in history.reversed) {
        store.add(keyword);
      }
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(MSXNewsPointSearchPage(
          controller: MSXNewsPointSearchController(
            repository: backend.repository(),
            historyStore: store,
          ),
        )),
      );
      await tester.pump();
      return backend;
    }

    testWidgets('home shows recent searches and trending', (tester) async {
      await pumpPage(tester, history: ['MSX', 'BTC']);
      expect(find.text('Recent Searches'), findsOneWidget);
      expect(find.text('MSX'), findsOneWidget);
      expect(find.text('Trending on MYSTONKS'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      // 标题本身已带 🔥 时不重复拼接，渲染单 🔥
      expect(find.text('🔥USDH Stablecoin Goes Live on Hyperliquid'),
          findsOneWidget);
    });

    testWidgets('no history hides recent searches block', (tester) async {
      await pumpPage(tester);
      expect(find.text('Recent Searches'), findsNothing);
    });

    testWidgets('tapping history fills field and shows results',
        (tester) async {
      final backend = await pumpPage(tester, history: ['BTC']);
      await tester.tap(find.text('BTC'));
      await tester.pump();
      await tester.pump();
      expect(backend.searchRequests.single?['keyword'], 'BTC');
      expect(find.text('Result for BTC'), findsOneWidget);
      expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .controller
              .text,
          'BTC');
      expect(find.text('Trending on MYSTONKS'), findsNothing);
    });

    testWidgets('no result state and clearing input returns home',
        (tester) async {
      await pumpPage(tester);
      await tester.enterText(find.byType(EditableText), 'none');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.pump();
      expect(find.text('No results found'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), '');
      await tester.pump();
      expect(find.text('Trending on MYSTONKS'), findsOneWidget);
    });

    testWidgets('clear history asks for confirmation first', (tester) async {
      await pumpPage(tester, history: ['BTC']);
      await tester.tap(find.byKey(MSXNewsPointSearchPage.clearHistoryKey));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Clear all recent searches?'), findsOneWidget);
      expect(find.text('BTC'), findsOneWidget, reason: '确认前不清空');

      await tester.tap(find.text('Confirm'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Recent Searches'), findsNothing);
    });
  });
}
