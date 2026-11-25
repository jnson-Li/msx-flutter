import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_list_controller.dart';

/// 分类置顶接口中的一个分类项
Map<String, dynamic> _positionItem(String key, String name,
        {List<String> titles = const ['A']}) =>
    {
      'class_key': key,
      'langs': [
        {'content': name}
      ],
      'class_name': name,
      'article_list': key == MSXNewsPointClassify.marketFlashKey
          ? null
          : [
              for (var i = 0; i < titles.length; i++)
                {'article_id': i + 1, 'title': '$name ${titles[i]}'},
            ],
    };

/// 文章列表接口返回
Map<String, dynamic> _articles(String prefix, {int count = 1}) => {
      'list': [
        for (var i = 0; i < count; i++)
          {'id': i + 1, 'article_id': i + 1, 'title': '$prefix $i'},
      ],
      'count': count,
    };

void main() {
  group('MSXNewsPointListController home modes', () {
    late List<String> paths;
    late List<Map?> params;
    late DateTime now;
    late Map<String, dynamic Function(Map? data)> handlers;

    MSXNewsPointListController build({
      String initialClassKey = '',
      Duration? tickerPollInterval,
    }) {
      paths = [];
      params = [];
      now = DateTime(2026, 11, 5, 12);
      return MSXNewsPointListController(
        initialClassKey: initialClassKey,
        now: () => now,
        tickerPollInterval: tickerPollInterval,
        repository: MSXNewsPointRepository(
          requestExecutor: ({required path, data, apiErrorHandler}) async {
            paths.add(path);
            params.add(data as Map?);
            final handler = handlers[path];
            if (handler == null) return null;
            return handler(data);
          },
        ),
      );
    }

    int requestCount(String path) => paths.where((e) => e == path).length;

    setUp(() {
      handlers = {
        MSXNewsPointRepository.classifyPositionPath: (_) => {
              'list': [
                _positionItem('k_pre', 'Pre-IPO Updates'),
                _positionItem(
                    MSXNewsPointClassify.marketFlashKey, 'Market News'),
                _positionItem('k_earn', 'Earnings & Events'),
                _positionItem('k_empty', 'Empty', titles: const []),
              ]
            },
        MSXNewsPointRepository.selectedArticlesPath: (_) =>
            _articles('Featured', count: 2),
        MSXNewsPointRepository.homeMarketFlashPath: (_) =>
            _articles('Flash', count: 5),
        MSXNewsPointRepository.classifyArticlesPath: (data) =>
            _articles('Section ${data?['class_key']}', count: 3),
      };
    });

    test('aggregate mode combines featured, classify sections and flashes',
        () async {
      final controller = build();
      await controller.loadSections();

      expect(params[paths.indexOf(MSXNewsPointRepository.classifyPositionPath)],
          {'place_type': 1, 'article_size': 5});
      expect(params[paths.indexOf(MSXNewsPointRepository.selectedArticlesPath)],
          {'size': MSXNewsPointSectionConfig.featuredMaxItems});
      expect(params[paths.indexOf(MSXNewsPointRepository.homeMarketFlashPath)],
          {'class_key': 'm-point-market', 'size': 5});

      final sections = controller.sections;
      // 精选置顶；快讯按分类置顶顺序插入；没有文章的分类丢弃
      expect(sections.map((e) => e.classKey),
          ['', 'k_pre', MSXNewsPointClassify.marketFlashKey, 'k_earn']);
      expect(sections.first.config, same(MSXNewsPointSectionConfig.featured));
      expect(sections.first.hasMore, isFalse);
      final market = sections[2];
      expect(market.title, 'Market News');
      expect(market.articleList.length, 5);
      expect(market.articleList.every((e) => e.isFlash), isTrue);
      expect(
          sections[3].config.displayStyle, MSXNewsPointDisplayStyle.textGroup);
    });

    test('featured section shows more than 5 articles from the backend',
        () async {
      handlers[MSXNewsPointRepository.selectedArticlesPath] =
          (_) => _articles('Featured', count: 8);
      final controller = build();
      await controller.loadSections();

      final featured = controller.sections.first;
      expect(featured.config.isFeatured, isTrue);
      expect(featured.articleList.length, 8);
      expect(featured.visibleArticles.length, 8);
    });

    test('market section is inserted after featured when not in position',
        () async {
      handlers[MSXNewsPointRepository.classifyPositionPath] = (_) => {
            'list': [_positionItem('k_pre', 'Pre-IPO Updates')]
          };
      final controller = build();
      await controller.loadSections();
      expect(controller.sections.map((e) => e.classKey),
          ['', MSXNewsPointClassify.marketFlashKey, 'k_pre']);
      // 分类列表未返回时标题留空，由页面使用本地化文案
      expect(controller.sections[1].title, '');
    });

    test('featured and flash failures only hide their own sections', () async {
      handlers[MSXNewsPointRepository.selectedArticlesPath] =
          (_) => throw Exception('featured');
      handlers[MSXNewsPointRepository.homeMarketFlashPath] =
          (_) => throw Exception('flash');
      final controller = build();
      await controller.loadSections();
      expect(controller.isError.value, isFalse);
      expect(controller.sections.map((e) => e.classKey), ['k_pre', 'k_earn']);
    });

    test('classify position failure enters error state', () async {
      handlers[MSXNewsPointRepository.classifyPositionPath] =
          (_) => throw Exception('network');
      final controller = build();
      await controller.loadSections();
      expect(controller.isError.value, isTrue);
      expect(controller.isLoading.value, isFalse);
    });

    test('single mode loads first page of the classify with config size',
        () async {
      final controller = build(initialClassKey: 'k_earn');
      controller.classifies.add(const MSXNewsPointClassify(
          classKey: 'k_earn', name: '财报', englishName: 'Earnings & Events'));
      await controller.loadSections();

      expect(requestCount(MSXNewsPointRepository.classifyPositionPath), 0);
      expect(params.single,
          {'class_key': 'k_earn', 'pageIndex': 1, 'pageSize': 5});
      final section = controller.sections.single;
      expect(section.title, '财报');
      expect(section.classKey, 'k_earn');
      expect(section.config.displayStyle, MSXNewsPointDisplayStyle.textGroup);
    });

    test('single mode for market news uses home flashes', () async {
      final controller =
          build(initialClassKey: MSXNewsPointClassify.marketFlashKey);
      await controller.loadSections();
      expect(paths.single, MSXNewsPointRepository.homeMarketFlashPath);
      final section = controller.sections.single;
      expect(section.config.isMarketFlash, isTrue);
      expect(section.articleList.every((e) => e.isFlash), isTrue);
    });

    test('single mode with no articles renders empty state', () async {
      handlers[MSXNewsPointRepository.classifyArticlesPath] =
          (_) => {'list': null, 'count': 0};
      final controller = build(initialClassKey: 'k_x');
      await controller.loadSections();
      expect(controller.sections, isEmpty);
      expect(controller.isError.value, isFalse);
    });

    test('selectClassify reuses cache within TTL and refetches after',
        () async {
      final controller = build();
      await controller.loadSections();
      await controller.selectClassify('k_pre');
      expect(controller.sections.single.classKey, 'k_pre');

      await controller.selectClassify('');
      expect(requestCount(MSXNewsPointRepository.classifyPositionPath), 1,
          reason: '聚合分类命中缓存，不重复请求');
      expect(controller.sections.first.classKey, '');

      now = now.add(MSXNewsPointListController.cacheTtl);
      await controller.selectClassify('k_pre');
      expect(requestCount(MSXNewsPointRepository.classifyArticlesPath), 2,
          reason: '缓存过期后重新请求');
    });

    test('selecting the current classify is a no-op', () async {
      final controller = build();
      await controller.loadSections();
      final count = paths.length;
      await controller.selectClassify('');
      expect(paths.length, count);
    });

    test('stale classify result does not override newer selection', () async {
      final slow = Completer<dynamic>();
      handlers[MSXNewsPointRepository.classifyArticlesPath] = (data) =>
          data?['class_key'] == 'k_slow'
              ? slow.future
              : _articles('Section ${data?['class_key']}');
      final controller = build();
      await controller.loadSections();

      final pending = controller.selectClassify('k_slow');
      await controller.selectClassify('k_fast');
      slow.complete(_articles('Section k_slow'));
      await pending;

      expect(controller.currentClassKey.value, 'k_fast');
      expect(controller.sections.single.classKey, 'k_fast');
      expect(controller.isLoading.value, isFalse);
    });

    test('cache hit cancels an in-flight request of another classify',
        () async {
      final controller = build();
      await controller.loadSections();
      final slow = Completer<dynamic>();
      handlers[MSXNewsPointRepository.classifyArticlesPath] =
          (_) => slow.future;

      final pending = controller.selectClassify('k_pre');
      await controller.selectClassify('');
      slow.complete(_articles('Section k_pre'));
      await pending;

      expect(controller.sections.first.classKey, '');
      expect(controller.sections.length, 4);
    });

    test('refresh failure keeps existing sections without error state',
        () async {
      final controller = build();
      await controller.loadSections();
      handlers[MSXNewsPointRepository.classifyPositionPath] =
          (_) => throw Exception('network');
      await controller.onRefresh();

      expect(controller.isError.value, isFalse);
      expect(controller.sections.length, 4);
    });

    test('classify list keeps local aggregate first and survives failure',
        () async {
      handlers[MSXNewsPointRepository.classifyListPath] = (_) => {
            'list': [
              {'class_key': 'k1', 'class_name': 'Market News'},
            ]
          };
      final controller = build();
      await controller.loadClassifies();
      expect(controller.classifies.map((e) => e.classKey), ['', 'k1']);
      expect(controller.classifies.first.isAggregate, isTrue);

      handlers[MSXNewsPointRepository.classifyListPath] =
          (_) => throw Exception('network');
      await controller.loadClassifies();
      expect(controller.classifies.map((e) => e.classKey), ['', 'k1']);
    });

    test('currentClassify falls back when list is not loaded yet', () {
      final controller = build(initialClassKey: ' k7 ');
      expect(controller.currentClassify.classKey, 'k7');
      expect(controller.currentClassify.isAggregate, isFalse);
      expect(build().currentClassify.isAggregate, isTrue);
    });

    test('banner failure keeps previous banners', () async {
      handlers[MSXNewsPointRepository.bannerPath] = (_) => {
            'list': [
              {
                'id': 1,
                'title': [
                  {'content': 'B'}
                ]
              }
            ]
          };
      final controller = build();
      await controller.loadBanners();
      expect(controller.banners.length, 1);

      handlers[MSXNewsPointRepository.bannerPath] =
          (_) => throw Exception('network');
      await controller.loadBanners();
      expect(controller.banners.length, 1);
    });

    test('ticker symbols poll on interval and update tickerSymbols', () async {
      var fetchCount = 0;
      handlers[MSXNewsPointRepository.tickerSymbolsPath] = (_) => [
            {
              'symbol': 'AAPL',
              'price': 100 + fetchCount++,
            }
          ];
      final controller =
          build(tickerPollInterval: const Duration(milliseconds: 50));
      controller.onInit();
      await Future<void>.delayed(Duration.zero);
      expect(controller.tickerSymbols.single.symbol, 'AAPL');
      expect(controller.isTickerPolling, isTrue);
      expect(fetchCount, 1);

      // 等待定时器触发第 1 次轮询
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(fetchCount, 2);

      // 标的无变化时不重复触发 assignAll
      handlers[MSXNewsPointRepository.tickerSymbolsPath] = (_) => [
            {'symbol': 'AAPL', 'price': 101}
          ];
      var assignNotified = false;
      controller.tickerSymbols.listen((_) => assignNotified = true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(assignNotified, isFalse, reason: '相同数据去重，不触发更新通知');

      controller.onClose();
      expect(controller.isTickerPolling, isFalse);
    });

    test('ticker symbols failure keeps existing symbols', () async {
      handlers[MSXNewsPointRepository.tickerSymbolsPath] = (_) => [
            {'symbol': 'NVDA'}
          ];
      final controller = build(tickerPollInterval: null);
      await controller.loadTickerSymbols();
      expect(controller.tickerSymbols.single.symbol, 'NVDA');

      handlers[MSXNewsPointRepository.tickerSymbolsPath] =
          (_) => throw Exception('network error');
      await controller.loadTickerSymbols();
      expect(controller.tickerSymbols.single.symbol, 'NVDA',
          reason: '异常时保留已有跑马灯数据，不报错或置空');
    });

    test('关闭页面后丢弃在途行情和首次加载结果', () async {
      final response = Completer<List<Map<String, String>>>();
      handlers[MSXNewsPointRepository.tickerSymbolsPath] =
          (_) => response.future;
      final controller = build(tickerPollInterval: null);
      controller.onInit();
      expect(controller.isTickerInitialLoading.value, isTrue);

      controller.onClose();
      response.complete([
        {'symbol': 'NVDA'}
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(controller.tickerSymbols, isEmpty);
      expect(controller.isTickerInitialLoading.value, isTrue);
    });

    test('pauseTickerPolling and resumeTickerPolling control polling',
        () async {
      var fetchCount = 0;
      handlers[MSXNewsPointRepository.tickerSymbolsPath] = (_) {
        fetchCount++;
        return [
          {'symbol': 'TSLA'}
        ];
      };
      final controller =
          build(tickerPollInterval: const Duration(milliseconds: 50));
      controller.onInit();
      await Future<void>.delayed(Duration.zero);
      expect(fetchCount, 1);
      expect(controller.isTickerPolling, isTrue);

      controller.pauseTickerPolling();
      expect(controller.isTickerPolling, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(fetchCount, 1, reason: '暂停期间不轮询');

      controller.resumeTickerPolling();
      expect(controller.isTickerPolling, isTrue);
      expect(fetchCount, 2, reason: '恢复后立即拉取');

      controller.onClose();
    });

    test(
        'lifecycle state pauses ticker polling on background and resumes on foreground',
        () async {
      var fetchCount = 0;
      handlers[MSXNewsPointRepository.tickerSymbolsPath] = (_) {
        fetchCount++;
        return [
          {'symbol': 'AMZN'}
        ];
      };
      final controller =
          build(tickerPollInterval: const Duration(milliseconds: 50));
      controller.onInit();
      await Future<void>.delayed(Duration.zero);
      expect(fetchCount, 1);
      expect(controller.isTickerPolling, isTrue);

      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(controller.isTickerPolling, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(fetchCount, 1);

      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(controller.isTickerPolling, isTrue);
      expect(fetchCount, 2);

      controller.onClose();
    });
  });
}
