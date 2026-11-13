import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  group('msxNewsPointJsonDecimalText', () {
    test('converts json numbers and strings at the parse boundary', () {
      expect(msxNewsPointJsonDecimalText(458.96), '458.96');
      expect(msxNewsPointJsonDecimalText(12), '12');
      expect(msxNewsPointJsonDecimalText(' 0.1 '), '0.1');
      // 科学计数法归一化为普通十进制文本
      expect(msxNewsPointJsonDecimalText(1e-7), '0.0000001');
    });

    test('invalid values return null', () {
      expect(msxNewsPointJsonDecimalText(null), isNull);
      expect(msxNewsPointJsonDecimalText('abc'), isNull);
      expect(msxNewsPointJsonDecimalText(double.nan), isNull);
      expect(msxNewsPointJsonDecimalText(double.infinity), isNull);
    });
  });

  group('MSXNewsPointRelatedSymbol (coins)', () {
    test('parses snapshot, converting percent rate with Decimal', () {
      final symbol = MSXNewsPointRelatedSymbol.fromJson({
        'coin': 'BTC',
        'coin_name': 'Bitcoin',
        'coin_type': 5,
        'current_price': 67321.5,
        'current_rate': 1.5,
        'pre_rate': '0',
        'is_collect': 0,
      })!;
      expect(symbol.name, 'Bitcoin');
      expect(symbol.coinType, MSXNewsPointCoinType.cryptoSpot);
      expect(symbol.supportsRealtime, isTrue);
      expect(symbol.snapshot!.priceText, '67321.5');
      // 1.5 为百分数值：+1.50%
      expect(symbol.snapshot!.changeRate, '0.015');
      expect(symbol.snapshot!.changeRateText, '+1.50%');
      expect(symbol.snapshot!.trend, MSXNewsPointTrend.up);
    });

    test('negative rate keeps sign and trend down', () {
      final symbol = MSXNewsPointRelatedSymbol.fromJson({
        'coin': 'ETH',
        'coin_type': 5,
        'current_price': 3000,
        'current_rate': -27,
      })!;
      expect(symbol.snapshot!.changeRateText, '-27.00%');
      expect(symbol.snapshot!.trend, MSXNewsPointTrend.down);
    });

    test('default quote mode (price and rate 0) has no snapshot', () {
      final symbol = MSXNewsPointRelatedSymbol.fromJson({
        'coin': 'AAPL.M-USDT',
        'coin_name': '',
        'coin_type': 1,
        'current_price': 0,
        'current_rate': 0,
        'market_session': 'regular',
      })!;
      expect(symbol.snapshot, isNull);
      // 缺少名称时用代码兜底展示
      expect(symbol.name, 'AAPL.M-USDT');
      expect(symbol.supportsRealtime, isTrue);
      expect(symbol.symbolKey, 'aapl.m_usdt');
    });

    test('zero price with non-zero rate shows rate and unknown price', () {
      final symbol = MSXNewsPointRelatedSymbol.fromJson({
        'coin': 'AAPL',
        'coin_type': 1,
        'current_price': 0,
        'current_rate': 0.5,
        'market_session': 'pre_market',
      })!;
      expect(symbol.snapshot!.priceText, '--');
      expect(symbol.snapshot!.changeRateText, '+0.50%');
      expect(symbol.snapshot!.isPreMarket, isTrue);
    });

    test('drops entries without coin or with unknown type', () {
      expect(MSXNewsPointRelatedSymbol.fromJson({'coin': '', 'coin_type': 1}),
          isNull);
      expect(MSXNewsPointRelatedSymbol.fromJson({'coin': 'X', 'coin_type': 4}),
          isNull);
      expect(MSXNewsPointRelatedSymbol.fromJson('BTC'), isNull);
    });

    test('coin type maps to the matching k-line market', () {
      expect(msxNewsPointKlineMarketType(MSXNewsPointCoinType.usStockSpot),
          MSXKlineMarketType.stock);
      expect(msxNewsPointKlineMarketType(MSXNewsPointCoinType.cryptoSpot),
          MSXKlineMarketType.spot);
      expect(msxNewsPointKlineMarketType(MSXNewsPointCoinType.cryptoFutures),
          MSXKlineMarketType.uType);
      expect(msxNewsPointKlineMarketType(MSXNewsPointCoinType.usStockFutures),
          MSXKlineMarketType.rwaFutures);
    });
  });

  group('MSXNewsPointDetailModel', () {
    test('parses tag_contents, author source and de-duplicates coins', () {
      final detail = MSXNewsPointDetailModel.fromJson({
        'id': 1,
        'title': [
          {'lang_key': 'en', 'content': 'T'}
        ],
        'author': ' editor ',
        'class_name': 'Markets',
        'tags': null,
        'tag_contents': [
          {'tag_key': 'a', 'content': 'Solana'},
          {'tag_key': 'b', 'content': ' '},
          {'tag_key': 'c', 'content': 'DAT'},
        ],
        'coins': [
          {'coin': 'AAPL.M-USDT', 'coin_type': 1},
          {'coin': 'AAPL.M-USDT', 'coin_type': 1, 'coin_name': 'dup'},
          {'coin': 'AAPL.M-USDT', 'coin_type': 3},
          {'coin': '', 'coin_type': 1},
        ],
        'publish_time': 1793808000000,
        'ctime': 1,
      })!;
      expect(detail.title, 'T');
      expect(detail.source, 'editor');
      expect(detail.tags, ['Solana', 'DAT']);
      // 同一代码不同类型视为不同标的
      expect(detail.relatedSymbols.map((e) => e.coinType), [
        MSXNewsPointCoinType.usStockSpot,
        MSXNewsPointCoinType.usStockFutures,
      ]);
      expect(detail.ctime, 1793808000000);
    });

    test('source falls back to class name when author is empty', () {
      final detail = MSXNewsPointDetailModel.fromJson(
          {'id': 1, 'author': '', 'class_name': '市场'})!;
      expect(detail.source, '市场');
    });

    test('zero-value object for a missing article returns null', () {
      expect(
          MSXNewsPointDetailModel.fromJson({
            'id': 0,
            'title': null,
            'content': null,
            'coins': null,
            'publish_time': 0,
          }),
          isNull);
    });

    test('immersive requires both style flag and cover url', () {
      final noCover = MSXNewsPointDetailModel.fromJson(
          {'id': 1, 'detail_style': 'immersive'})!;
      expect(noCover.detailStyle, MSXNewsPointDetailStyle.standard);
      expect(noCover.immersiveCoverUrl, isNull);

      final immersive = MSXNewsPointDetailModel.fromJson({
        'id': 1,
        'detail_style': 'immersive',
        'immersive_cover_url': 'https://cdn.example.com/a.jpg',
      })!;
      expect(immersive.detailStyle, MSXNewsPointDetailStyle.immersive);
      expect(immersive.immersiveCoverUrl, 'https://cdn.example.com/a.jpg');
    });

    test('missing extras default to empty and standard', () {
      final detail = MSXNewsPointDetailModel.fromJson({'id': 1})!;
      expect(detail.tags, isEmpty);
      expect(detail.relatedSymbols, isEmpty);
      expect(detail.source, isNull);
      expect(detail.detailStyle, MSXNewsPointDetailStyle.standard);
    });
  });

  group('MSXNewsPointDetailModel share fields', () {
    test('parses alias and class_name_en used by the research share link', () {
      final detail = MSXNewsPointDetailModel.fromJson({
        'id': 12,
        'alias': ' apple-earnings ',
        'class_name': '财报',
        'class_name_en': ' Earnings ',
        'title': 'T',
      })!;
      expect(detail.alias, 'apple-earnings');
      // 取英文分类名，不使用随语言变化的 class_name
      expect(detail.classKey, 'Earnings');
    });

    test('missing alias and category default to empty strings', () {
      final detail =
          MSXNewsPointDetailModel.fromJson({'id': 12, 'title': 'T'})!;
      expect(detail.alias, '');
      expect(detail.classKey, '');
    });
  });
}
