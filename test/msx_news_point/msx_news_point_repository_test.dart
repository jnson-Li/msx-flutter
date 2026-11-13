import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

void main() {
  group('MSXNewsPointRepository Tests', () {
    test('getClassifyPosition sends expected params and parses sections',
        () async {
      String? requestedPath;
      Map? requestedData;

      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          requestedPath = path;
          requestedData = data as Map?;
          return {
            'list': [
              {
                'class_key': 'm_point_classify_1',
                'langs': [
                  {'content': '2026年10月28日'}
                ],
                'class_name': 'Markets',
                'article_list': [
                  {
                    'article_id': 11,
                    'title': 'Jito 基金会举行电话会议',
                    'abstract': '市场最新消息显示...',
                    'ctime': 1761900000000,
                  }
                ],
              }
            ]
          };
        },
      );

      final sections =
          await mockRepo.getClassifyPosition(placeType: 1, articleSize: 3);

      expect(requestedPath, MSXNewsPointRepository.classifyPositionPath);
      expect(requestedData, {'place_type': 1, 'article_size': 3});
      expect(sections.length, 1);
      expect(sections.first.title, '2026年10月28日');
      expect(sections.first.classKey, 'm_point_classify_1');
      expect(sections.first.articleList.first.articleId, 11);
    });

    test('getArticleDetail validates id and parses detail model', () async {
      Map? requestedData;
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          requestedData = data as Map?;
          return {
            'id': 100,
            'title': [
              {'content': '测试详情标题'}
            ],
            'abstract': [
              {'content': '测试摘要'}
            ],
            'content': [
              {'content': '<p>正文内容</p>'}
            ],
            'ctime': 1761900000000,
          };
        },
      );

      // id <= 0 should return null without requesting
      final invalidResult = await mockRepo.getArticleDetail(id: 0);
      expect(invalidResult, isNull);

      final detail = await mockRepo.getArticleDetail(id: 100);
      // 渠道传 key 字符串（接口 channel_type），不是旧版数字 link_type
      expect(requestedData, {'id': 100, 'channel_type': 'other'});
      expect(detail, isNotNull);
      expect(detail!.id, 100);
      expect(detail.title, '测试详情标题');
      expect(detail.contentHtml, '<p>正文内容</p>');
    });

    test('getCoinData sends coins array and parses quotes', () async {
      String? requestedPath;
      Map? requestedData;
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          requestedPath = path;
          requestedData = data as Map?;
          return [
            {
              'coin': 'AAPL.M-USDT',
              'current_price': 185.5,
              'current_rate': 2.5,
              'market_session': 'pre_market',
            },
            {
              'coin': 'BTC',
              'current_price': 65000.0,
              'current_rate': -1.2,
              'market_session': 'regular',
            }
          ];
        },
      );

      final emptyResult = await mockRepo.getCoinData([]);
      expect(emptyResult, isEmpty);

      final quotes = await mockRepo.getCoinData([
        {'coin': 'AAPL.M-USDT', 'coin_type': 1},
        {'coin': 'BTC', 'coin_type': 5},
      ]);

      expect(requestedPath, MSXNewsPointRepository.coinDataPath);
      expect(requestedData, {
        'coins': [
          {'coin': 'AAPL.M-USDT', 'coin_type': 1},
          {'coin': 'BTC', 'coin_type': 5},
        ]
      });
      expect(quotes.length, 2);
      expect(quotes[0].symbolKey, 'aapl.m_usdt');
      expect(quotes[0].close, '185.5');
      expect(quotes[0].changeRate, '0.025');
      expect(quotes[0].marketSession, 'pre_market');
      expect(quotes[0].isPreMarket, isTrue);

      expect(quotes[1].symbolKey, 'btc');
      expect(quotes[1].close, '65000');
      expect(quotes[1].changeRate, '-0.012');
    });

    test('getCoinData drops default-mode entries with zero price and rate',
        () async {
      // 价格与涨幅同时为 0 是接口默认行情模式，不能覆盖为 0 报价，界面应展示 `--`
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async => [
          {'coin': 'AAPL.M-USDT', 'current_price': 0, 'current_rate': 0},
          {'coin': 'TSLA.M-USDT', 'current_price': 0, 'current_rate': 1.5},
        ],
      );

      final quotes = await mockRepo.getCoinData([
        {'coin': 'AAPL.M-USDT', 'coin_type': 1},
        {'coin': 'TSLA.M-USDT', 'coin_type': 1},
      ]);

      expect(quotes.map((q) => q.symbolKey), ['tsla.m_usdt']);
      // 只有涨幅时价格保持缺失，不展示 0 价格
      expect(quotes.single.close, isNull);
      expect(quotes.single.changeRate, '0.015');
    });

    group('getCoinData extended session quotes', () {
      // 结构取自 DEV 环境 coin-data 真实返回：盘前 current_* 为上一交易日收盘价，
      // 实时变动的盘前价在 extended_quote
      Map<String, dynamic> coin({
        String session = 'pre_market',
        num currentPrice = 186.64,
        num currentRate = 2.78,
        String extendedSession = 'pre_market',
        num extendedPrice = 176.87,
        num extendedRate = -5.23,
      }) =>
          {
            'coin': 'NVDA',
            'coin_type': 1,
            'current_price': currentPrice,
            'current_rate': currentRate,
            'market_session': session,
            'regular_quote': {
              'price': currentPrice,
              'rate': currentRate,
              'price_type': 'close',
            },
            'extended_quote': {
              'price': extendedPrice,
              'rate': extendedRate,
              'session': extendedSession,
              'price_type': 'realtime',
            },
          };

      Future<MSXNewsPointQuote?> parse(Map<String, dynamic> item) async {
        final repo = MSXNewsPointRepository(
          requestExecutor: ({required path, data, apiErrorHandler}) async =>
              [item],
        );
        final quotes = await repo.getCoinData([
          {'coin': 'NVDA', 'coin_type': 1}
        ]);
        return quotes.isEmpty ? null : quotes.single;
      }

      test('pre-market keeps last close and stores realtime extended quote',
          () async {
        final quote = await parse(coin());
        // 主行情为常规时段价格，扩展时段实时价单独保存，供第二行展示
        expect(quote?.close, '186.64');
        expect(quote?.changeRate, '0.0278');
        expect(quote?.extendedClose, '176.87');
        expect(quote?.extendedChangeRate, '-0.0523');
        expect(quote?.isPreMarket, isTrue);
        expect(quote?.isExtendedSession, isTrue);
      });

      test('after_hours session is recognized as extended', () async {
        final quote = await parse(
            coin(session: 'after_hours', extendedSession: 'after_hours'));
        expect(quote?.isAfterHours, isTrue);
        expect(quote?.extendedClose, '176.87');
      });

      test('extended quote alone still produces a quote', () async {
        final quote = await parse(coin(currentPrice: 0, currentRate: 0));
        expect(quote?.close, isNull);
        expect(quote?.extendedClose, '176.87');
      });

      test('regular session keeps current price only', () async {
        final quote = await parse(coin(session: 'regular'));
        expect(quote?.close, '186.64');
        expect(quote?.changeRate, '0.0278');
        expect(quote?.extendedClose, isNull);
        expect(quote?.isExtendedSession, isFalse);
      });

      test('extended quote of another session is ignored', () async {
        final quote = await parse(coin(extendedSession: 'after_hours'));
        expect(quote?.close, '186.64');
        expect(quote?.extendedClose, isNull);
      });

      test('empty extended price falls back to current price', () async {
        final quote = await parse(coin(extendedPrice: 0, extendedRate: 0));
        expect(quote?.close, '186.64');
        expect(quote?.changeRate, '0.0278');
      });

      test(
          'closed session with after_hours extended quote preserves extended quote for RWA spot',
          () async {
        final quote = await parse({
          'coin': 'NVDA',
          'coin_type': 1,
          'current_price': 168.9,
          'current_rate': -5.47,
          'market_session': 'closed',
          'extended_quote': {
            'price': 170.5,
            'rate': 0.95,
            'session': 'after_hours',
            'price_type': 'close',
          },
        });
        expect(quote?.coinType, 1);
        expect(quote?.symbolKey, 'nvda');
        expect(quote?.close, '168.9');
        expect(quote?.changeRate, '-0.0547');
        expect(quote?.extendedClose, '170.5');
        expect(quote?.extendedChangeRate, '0.0095');
        expect(quote?.isAfterHours, isTrue);
        expect(quote?.isPreMarket, isFalse);
        expect(quote?.isExtendedSession, isTrue);
      });

      test(
          'closed session with after_hours extended quote preserves extended quote for RWA futures',
          () async {
        final quote = await parse({
          'coin': 'NVDA',
          'coin_type': 3,
          'current_price': 168.9,
          'current_rate': -5.47,
          'market_session': 'closed',
          'extended_quote': {
            'price': 170.5,
            'rate': 0.95,
            'session': 'after_hours',
            'price_type': 'close',
          },
        });
        expect(quote?.coinType, 3);
        expect(quote?.symbolKey, 'nvda');
        expect(quote?.quoteKey, '3:nvda');
        expect(quote?.close, '168.9');
        expect(quote?.extendedClose, '170.5');
        expect(quote?.extendedChangeRate, '0.0095');
        expect(quote?.isAfterHours, isTrue);
        expect(quote?.isExtendedSession, isTrue);
      });

      test(
          'closed session with pre_market extended quote preserves pre_market quote',
          () async {
        final quote = await parse({
          'coin': 'AAPL',
          'coin_type': 1,
          'current_price': 348.51,
          'current_rate': -0.62,
          'market_session': 'closed',
          'extended_quote': {
            'price': 350.0,
            'rate': 0.43,
            'session': 'pre_market',
            'price_type': 'realtime',
          },
        });
        expect(quote?.isPreMarket, isTrue);
        expect(quote?.isAfterHours, isFalse);
        expect(quote?.extendedClose, '350');
        expect(quote?.extendedChangeRate, '0.0043');
        expect(quote?.isExtendedSession, isTrue);
      });

      test('all-zero default quote still has no snapshot', () async {
        final quote = await parse(coin(
            currentPrice: 0,
            currentRate: 0,
            extendedPrice: 0,
            extendedRate: 0));
        expect(quote, isNull);
      });
    });

    test('default repository does not fall back to mock data', () {
      // 麦点数据全部走真实接口：未注入时不存在默认 mock 执行器
      expect(MSXNewsPointRepository.debugDefaultRequestExecutor, isNull);
    });

    test(
        'getClassifyList sends Map<String, dynamic> and parses dynamic raw maps safely',
        () async {
      dynamic receivedData;
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          receivedData = data;
          // 模拟返回包含 _ConstMap<dynamic, dynamic> 的列表结构
          return const <dynamic, dynamic>{
            'list': [
              <dynamic, dynamic>{
                'class_key': 'm_point_market',
                'class_name': 'Market News',
                'langs': [
                  <dynamic, dynamic>{'content': '市场快讯'}
                ],
              }
            ]
          };
        },
      );

      final list = await mockRepo.getClassifyList();
      expect(receivedData, isA<Map<String, dynamic>>());
      expect(list.length, 1);
      expect(list.first.classKey, 'm_point_market');
      expect(list.first.name, '市场快讯');
      expect(list.first.englishName, 'Market News');
    });
  });
}
