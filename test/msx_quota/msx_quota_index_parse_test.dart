import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';

/// 最小合法的一行，各用例只覆盖其中一个字段。
Map<String, dynamic> _row(Map<String, dynamic> extra) {
  return {'symbol': 'I:DJI', 'price': 1, ...extra};
}

void main() {
  group('MSXQuotaIndexQuote.tryParse 价格和代码', () {
    test('缺少代码或价格的行被丢弃，不用 0 填一个假报价', () {
      expect(MSXQuotaIndexQuote.tryParse({'price': 1}), isNull);
      expect(MSXQuotaIndexQuote.tryParse({'symbol': '  ', 'price': 1}), isNull);
      expect(MSXQuotaIndexQuote.tryParse({'symbol': 'I:DJI'}), isNull);
      expect(MSXQuotaIndexQuote.tryParse(null), isNull);
      expect(MSXQuotaIndexQuote.tryParse('not-a-row'), isNull);
    });

    test('价格为空串、空白、非法字符串或布尔值时丢弃', () {
      for (final price in ['', '  ', 'abc', true]) {
        expect(
          MSXQuotaIndexQuote.tryParse(_row({'price': price})),
          isNull,
          reason: 'price=$price',
        );
      }
    });

    test('价格支持数字、字符串和极小的科学计数值，精度不丢', () {
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'price': 1.5}))?.price,
        Decimal.parse('1.5'),
      );
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'price': ' 51966.03 '}))?.price,
        Decimal.parse('51966.03'),
      );
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'price': 1e-7}))?.price,
        Decimal.parse('0.0000001'),
      );
    });

    test('代码两侧空白会被去掉，名称缺失时为空串', () {
      final quote = MSXQuotaIndexQuote.tryParse(_row({'symbol': ' I:DJI '}));

      expect(quote?.symbol, 'I:DJI');
      expect(quote?.name, isEmpty);
    });

    test('泛型 Map 也能解析', () {
      final raw = <dynamic, dynamic>{'symbol': 'I:SPX', 'price': 2};

      expect(MSXQuotaIndexQuote.tryParse(raw)?.symbol, 'I:SPX');
    });
  });

  group('MSXQuotaIndexQuote.tryParse 时间和走势', () {
    test('updatedAt 支持整数、小数、带空白字符串，非法时为空', () {
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'updatedAt': 7}))?.updatedAt,
        7,
      );
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'updatedAt': 12.9}))?.updatedAt,
        12,
      );
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'updatedAt': ' 77 '}))?.updatedAt,
        77,
      );
      expect(
        MSXQuotaIndexQuote.tryParse(_row({'updatedAt': 'x'}))?.updatedAt,
        isNull,
      );
      expect(MSXQuotaIndexQuote.tryParse(_row({}))?.updatedAt, isNull);
    });

    test('trend 不是列表时走势为空，报价仍保留', () {
      final quote = MSXQuotaIndexQuote.tryParse(_row({'trend': 'bad'}));

      expect(quote?.price, Decimal.one);
      expect(quote?.points, isEmpty);
    });

    test('走势点的时间和数值支持字符串，缺任一项的点被跳过', () {
      final quote = MSXQuotaIndexQuote.tryParse(_row({
        'trend': [
          {'timestamp': '5', 'value': '2.5'},
          {'timestamp': 6},
          {'value': 3},
          {'timestamp': 'x', 'value': 3},
          'bad',
          {'timestamp': 7, 'value': 4},
        ],
      }));

      expect(
        quote?.points.map((point) => '${point.timestamp}:${point.value}'),
        ['5:2.5', '7:4.0'],
      );
    });
  });

  group('MSXQuotaIndexOverview.parse 列表', () {
    test('list 不是列表时当成空列表，range 缺失时为空串', () {
      final notList = MSXQuotaIndexOverview.parse({'range': '1d', 'list': 'x'});
      final missing = MSXQuotaIndexOverview.parse({'list': []});

      expect(notList.quotes, isEmpty);
      expect(notList.range, '1d');
      expect(missing.range, isEmpty);
    });

    test('泛型 Map 的响应也能解析', () {
      final raw = <dynamic, dynamic>{
        'range': '1d',
        'list': [
          {'symbol': 'I:DJI', 'price': 3},
        ],
      };

      expect(MSXQuotaIndexOverview.parse(raw).quotes.single.symbol, 'I:DJI');
    });
  });

  group('MSXQuotaIndexTick.tryParseMessage 推送帧', () {
    test('不是 index_ticker 事件或缺少 data 时忽略', () {
      expect(
        MSXQuotaIndexTick.tryParseMessage({
          'event': 'subscribed',
          'data': {'symbol': 'I:DJI', 'price': 3},
        }),
        isNull,
      );
      expect(
        MSXQuotaIndexTick.tryParseMessage({'event': 'index_ticker'}),
        isNull,
      );
      expect(
        MSXQuotaIndexTick.tryParseMessage({
          'event': 'index_ticker',
          'data': 'x',
        }),
        isNull,
      );
    });

    test('价格为空串或缺代码时忽略', () {
      expect(
        MSXQuotaIndexTick.tryParseMessage({
          'event': 'index_ticker',
          'data': {'symbol': 'I:DJI', 'price': ''},
        }),
        isNull,
      );
      expect(
        MSXQuotaIndexTick.tryParseMessage({
          'event': 'index_ticker',
          'data': {'price': 3},
        }),
        isNull,
      );
    });

    test('data 里没有代码时用顶层 symbol，两处都有时以 data 为准', () {
      final fallback = MSXQuotaIndexTick.tryParseMessage({
        'event': 'index_ticker',
        'symbol': 'I:SPX',
        'data': {'price': 3},
      });
      final nested = MSXQuotaIndexTick.tryParseMessage({
        'event': 'index_ticker',
        'symbol': 'I:SPX',
        'data': {'symbol': 'I:DJI', 'price': 3},
      });

      expect(fallback?.symbol, 'I:SPX');
      expect(nested?.symbol, 'I:DJI');
    });

    test('涨跌额、涨跌幅、时间缺失时为空，不补 0', () {
      final tick = MSXQuotaIndexTick.tryParseMessage({
        'event': 'index_ticker',
        'data': {'symbol': 'I:DJI', 'price': 3},
      });

      // 先确认合法帧被解析出来，否则 null 判空会让"帧被丢弃"也通过。
      expect(tick, isNotNull);
      expect(tick!.changeValue, isNull);
      expect(tick.changePercent, isNull);
      expect(tick.updatedAt, isNull);
    });
  });
}
