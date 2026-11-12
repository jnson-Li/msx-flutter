import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/mock/msx_news_point_mock_data.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

void main() {
  group('MSXNewsPointRepository feed endpoints', () {
    late List<String> paths;
    late List<Map?> params;

    MSXNewsPointRepository repoReturning(dynamic Function(String path) body) {
      paths = [];
      params = [];
      return MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          paths.add(path);
          params.add(data as Map?);
          return body(path);
        },
      );
    }

    test('getClassifyPosition sends place type and article size', () async {
      final repo = repoReturning((_) => {'list': null});
      final sections = await repo.getClassifyPosition();
      expect(paths.single, MSXNewsPointRepository.classifyPositionPath);
      expect(params.single, {'place_type': 1, 'article_size': 5});
      expect(sections, isEmpty);
    });

    test('getClassifyPosition keeps empty sections and de-duplicates by key',
        () async {
      final repo = repoReturning((_) => {
            'list': [
              {
                'class_key': MSXNewsPointClassify.marketFlashKey,
                'class_name': 'Market News',
                'article_list': null,
              },
              {
                'class_key': 'k1',
                'class_name': 'A',
                'article_list': [
                  {'article_id': 1, 'title': 'T'}
                ],
              },
              {'class_key': 'k1', 'class_name': 'Dup', 'article_list': []},
              {'class_name': 'NoKey'},
            ]
          });
      final sections = await repo.getClassifyPosition();
      expect(sections.map((e) => e.classKey),
          [MSXNewsPointClassify.marketFlashKey, 'k1']);
      expect(sections.first.articleList, isEmpty);
    });

    test('getClassifyList parses, filters invalid and de-duplicates', () async {
      final repo = repoReturning((_) => {
            'list': [
              {
                'class_key': 'k1',
                'langs': [
                  {'content': '市场快讯'}
                ],
                'class_name': 'Market News'
              },
              {'class_key': 'k1', 'class_name': 'Duplicated'},
              {'class_key': 'k2'},
            ]
          });
      final list = await repo.getClassifyList();
      expect(paths.single, MSXNewsPointRepository.classifyListPath);
      expect(list.map((e) => e.name), ['市场快讯']);
      expect(list.single.englishName, 'Market News');
    });

    test('getSelectedArticles sends positive size and parses handpick image',
        () async {
      final repo = repoReturning((_) => {
            'list': [
              {
                'id': 1,
                'title': 'Featured',
                'handpick_img_url': 'https://cdn.example.com/p.png',
                'publish_time': 1793808000000,
              },
            ]
          });
      expect(await repo.getSelectedArticles(size: 0), isEmpty);
      expect(paths, isEmpty);

      final list = await repo.getSelectedArticles(size: 5);
      expect(paths.single, MSXNewsPointRepository.selectedArticlesPath);
      expect(params.single, {'size': 5});
      expect(list.single.coverImgUrl, 'https://cdn.example.com/p.png');
      expect(list.single.ctime, 1793808000000);
    });

    test('getHomeMarketFlashes uses market class key and marks flashes',
        () async {
      final repo = repoReturning((_) => {
            'list': [
              {'id': 3, 'title': 'Flash', 'ctime': 1793808000000},
            ]
          });
      final list = await repo.getHomeMarketFlashes(size: 5);
      expect(paths.single, MSXNewsPointRepository.homeMarketFlashPath);
      expect(params.single, {'class_key': 'm-point-market', 'size': 5});
      expect(list.single.isFlash, isTrue);
      expect(list.single.articleId, 3);
    });

    test('getClassifyArticles sends pageIndex/pageSize and reads count',
        () async {
      final repo = repoReturning((_) => {
            'list': [
              {'article_id': 1, 'title': 'A'},
              {'article_id': 2, 'title': ''},
            ],
            'count': 21,
            'pageIndex': 1,
            'pageSize': 2,
          });
      final page =
          await repo.getClassifyArticles(classKey: 'k6', page: 1, size: 2);
      expect(paths.single, MSXNewsPointRepository.classifyArticlesPath);
      expect(params.single, {'class_key': 'k6', 'pageIndex': 1, 'pageSize': 2});
      expect(page.list.map((e) => e.articleId), [1]);
      expect(page.hasMore, isTrue);
    });

    test('getClassifyArticles skips request for empty class key', () async {
      final repo = repoReturning((_) => {'list': []});
      final page =
          await repo.getClassifyArticles(classKey: ' ', page: 1, size: 20);
      expect(paths, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('getMarketFlashPage uses market class key and parses summary',
        () async {
      final repo = repoReturning((_) => {
            'list': [
              {'id': 1, 'title': 'A', 'summary': 's', 'ctime': 1},
            ],
            'count': 1,
          });
      final page = await repo.getMarketFlashPage(page: 1);
      expect(paths.single, MSXNewsPointRepository.marketFlashPagePath);
      expect(params.single,
          {'class_key': 'm-point-market', 'pageIndex': 1, 'pageSize': 20});
      expect(page.list.single.summary, 's');
      expect(page.hasMore, isFalse);
    });

    test('searchArticles sends keyword and size only, never pages', () async {
      final repo = repoReturning((_) => {
            'suggestions': null,
            'articles': [
              {'id': 1, 'title': 'BTC'}
            ],
          });
      final empty = await repo.searchArticles(keyword: '   ');
      expect(empty.list, isEmpty);
      expect(paths, isEmpty);

      final result = await repo.searchArticles(keyword: ' btc ', size: 10);
      expect(params.single, {'keyword': 'btc', 'size': 10});
      expect(result.list.single.title, 'BTC');
      expect(result.hasMore, isFalse);

      // 接口不分页：第 2 页不发起请求
      final second = await repo.searchArticles(keyword: 'btc', page: 2);
      expect(second.list, isEmpty);
      expect(paths.length, 1);
    });

    test('searchArticles truncates keyword to 50 characters', () async {
      final repo = repoReturning((_) => {'articles': null});
      final long = List.filled(60, '麦').join();
      final result = await repo.searchArticles(keyword: long);
      expect((params.single!['keyword'] as String).runes.length, 50);
      expect(result.list, isEmpty);
    });

    test('getRelatedArticles reads articles and excludes current article',
        () async {
      final repo = repoReturning((_) => {
            'articles': [
              {'article_id': 7, 'title': 'Self'},
              {'article_id': 8, 'title': 'Other'},
            ]
          });
      expect(await repo.getRelatedArticles(articleId: 0), isEmpty);
      expect(paths, isEmpty);
      final related = await repo.getRelatedArticles(articleId: 7);
      expect(params.single, {'id': 7, 'size': 5});
      expect(related.map((e) => e.articleId), [8]);
    });

    test('getArticleDetail returns null for the zero-value object', () async {
      final repo = repoReturning((_) => {'id': 0, 'title': null});
      expect(await repo.getArticleDetail(id: 5), isNull);
    });

    test('getBanners sends position and size, getHotSearch parses list',
        () async {
      final repo =
          repoReturning((path) => path == MSXNewsPointRepository.bannerPath
              ? {
                  'list': [
                    {
                      'id': 1,
                      'title': [
                        {'content': 'B'}
                      ]
                    },
                    {'id': 2},
                  ]
                }
              : {
                  'list': [
                    {'article_id': 1, 'title': 'Hot'}
                  ]
                });
      expect((await repo.getBanners()).length, 1);
      expect(params.first, {'position': '1', 'size': 10});
      expect((await repo.getHotSearch()).single.title, 'Hot');
      expect(params.last, {'size': 10});
    });
  });

  group('MSXNewsPointMockData through repository parsing', () {
    final now = DateTime(2026, 11, 5, 12);
    final repo = MSXNewsPointRepository(
      requestExecutor: ({required path, data, apiErrorHandler}) async =>
          MSXNewsPointMockData.respond(path, (data as Map?) ?? const {},
              now: now),
    );

    test('classify-position returns home classifies with market placeholder',
        () async {
      final sections = await repo.getClassifyPosition();
      expect(sections.map((e) => e.title).toList(), [
        'Pre-IPO Updates',
        'Market News',
        'Sectors & Themes',
        'Earnings & Events',
        'Key Assets',
        'Recaps & Weekly',
        'Trader Insights',
        'Beginner & Education',
      ]);
      final market = sections[1];
      expect(market.config.isMarketFlash, isTrue);
      expect(market.articleList, isEmpty);
      expect(sections.first.visibleArticles.length, 3);
    });

    test('selected and home flashes follow requested size', () async {
      expect((await repo.getSelectedArticles(size: 5)).length, 5);
      final flashes = await repo.getHomeMarketFlashes(size: 5);
      expect(flashes.length, 5);
      expect(flashes.every((e) => e.isFlash), isTrue);
    });

    test('paged endpoints stop at mock total', () async {
      final last = await repo.getClassifyArticles(
          classKey: MSXNewsPointMockData.traderKey, page: 3, size: 20);
      expect(last.list.length, MSXNewsPointMockData.pagedTotal - 40);
      expect(last.hasMore, isFalse);

      final beyond = await repo.getClassifyArticles(
          classKey: MSXNewsPointMockData.traderKey, page: 4, size: 20);
      expect(beyond.list, isEmpty);
      expect(beyond.hasMore, isFalse);

      final flash = await repo.getMarketFlashPage(page: 1, size: 20);
      expect(flash.list.length, 20);
      expect(flash.hasMore, isTrue);
    });

    test('unknown class key returns an empty page', () async {
      final page = await repo.getClassifyArticles(classKey: 'missing', page: 1);
      expect(page.list, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('classify list, banner, detail, search and hot search parse',
        () async {
      final classifies = await repo.getClassifyList();
      expect(classifies.length, 11);
      expect(classifies.any((e) => e.isMarketFlash), isTrue);

      expect((await repo.getBanners()).length, 2);

      final detail = await repo.getArticleDetail(id: 1002);
      expect(detail!.tags, ['Fotbal', 'Solana', 'DAT']);
      expect(detail.relatedSymbols.map((e) => e.coinType), [
        MSXNewsPointCoinType.usStockSpot,
        MSXNewsPointCoinType.usStockSpot,
        MSXNewsPointCoinType.cryptoSpot,
      ]);
      // 默认行情模式（0 值）没有快照，非 0 报价有快照
      expect(detail.relatedSymbols.first.snapshot, isNull);
      expect(detail.relatedSymbols.last.snapshot!.changeRateText, '-1.25%');
      final plain = await repo.getArticleDetail(id: 1001);
      expect(plain!.relatedSymbols, isEmpty);
      expect(plain.tags, isEmpty);

      final search = await repo.searchArticles(keyword: 'weekly');
      expect(search.list, isNotEmpty);
      expect(search.list.every((e) => e.title.toLowerCase().contains('weekly')),
          isTrue);

      expect((await repo.getHotSearch()).length, 10);
      expect((await repo.getRelatedArticles(articleId: 1)).length, 5);
    });
  });
}
