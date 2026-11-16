import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';

MSXQuotaIndexQuote _quote({
  String symbol = 'I:DJI',
  String name = '快照',
  String? price = '100',
  String? percent = '1',
  int? updatedAt = 100,
  List<MSXQuotaIndexPoint> points = const [],
}) {
  return MSXQuotaIndexQuote(
    symbol: symbol,
    name: name,
    price: price == null ? null : Decimal.parse(price),
    openPrice: Decimal.parse('90'),
    changeValue: Decimal.parse('10'),
    changePercent: percent == null ? null : Decimal.parse(percent),
    updatedAt: updatedAt,
    points: points,
  );
}

MSXQuotaIndexPoint _point(int timestamp, double value) {
  return MSXQuotaIndexPoint(timestamp: timestamp, value: value);
}

void main() {
  group('msxQuotaIndexPreferSnapshot 快照与实时报价合并', () {
    test('没有快照时保留已显示的实时报价', () {
      final live = _quote(name: '', price: '200', updatedAt: 200);

      expect(msxQuotaIndexPreferSnapshot(live, null), same(live));
      expect(msxQuotaIndexPreferSnapshot(null, null), isNull);
    });

    test('没有实时报价、报价为空或代码不一致时直接用快照', () {
      final snapshot = _quote();

      expect(msxQuotaIndexPreferSnapshot(null, snapshot), same(snapshot));
      expect(
        msxQuotaIndexPreferSnapshot(
            MSXQuotaIndexQuote.pending('I:DJI'), snapshot),
        same(snapshot),
      );
      expect(
        msxQuotaIndexPreferSnapshot(
          _quote(symbol: 'I:SPX', price: '999', updatedAt: 999),
          snapshot,
        ),
        same(snapshot),
      );
    });

    test('实时报价没有价格时，即使时间更新也用快照', () {
      final snapshot = _quote(updatedAt: 100);

      expect(
        msxQuotaIndexPreferSnapshot(
          _quote(price: null, updatedAt: 300),
          snapshot,
        ),
        same(snapshot),
      );
    });

    test('实时报价比快照旧或一样新时用快照', () {
      final snapshot = _quote(updatedAt: 100);

      expect(
        msxQuotaIndexPreferSnapshot(
          _quote(price: '1', updatedAt: 50),
          snapshot,
        ),
        same(snapshot),
      );
      expect(
        msxQuotaIndexPreferSnapshot(
          _quote(price: '1', updatedAt: 100),
          snapshot,
        ),
        same(snapshot),
      );
    });

    test('实时报价没有时间戳时用快照', () {
      final snapshot = _quote(updatedAt: 100);

      expect(
        msxQuotaIndexPreferSnapshot(
          _quote(price: '1', updatedAt: null),
          snapshot,
        ),
        same(snapshot),
      );
    });

    test('实时报价更新时保留价格和时间，名称与开盘价用快照，走势接在快照后', () {
      final snapshot = _quote(
        name: '道琼斯',
        updatedAt: 100,
        points: [_point(1, 5), _point(2, 6)],
      );
      final live = _quote(
        name: '',
        price: '200',
        percent: '2',
        updatedAt: 300,
        points: [_point(300, 200)],
      );

      final merged = msxQuotaIndexPreferSnapshot(live, snapshot)!;

      expect(merged.name, '道琼斯');
      expect(merged.price, Decimal.parse('200'));
      expect(merged.changePercent, Decimal.parse('2'));
      expect(merged.openPrice, Decimal.parse('90'));
      expect(merged.updatedAt, 300);
      expect(merged.spark, [5, 6, 200]);
    });

    test('快照走势里已有更晚的点时，实时走势按时间补在后面且不重复', () {
      final snapshot = _quote(
        updatedAt: 100,
        points: [_point(100, 5), _point(200, 6)],
      );
      final live = _quote(
        price: '9',
        updatedAt: 300,
        points: [_point(100, 4), _point(200, 6), _point(300, 9)],
      );

      final merged = msxQuotaIndexPreferSnapshot(live, snapshot)!;

      // 比快照末尾更早或同一时间的点不再追加，只补更晚的 300。
      expect(merged.spark, [5, 6, 9]);
    });
  });

  group('msxQuotaIndexAppendPoint 走势追加', () {
    test('同一时间同一价格返回原列表，不新建对象', () {
      final base = [_point(100, 1), _point(400, 2)];

      expect(
        identical(
            msxQuotaIndexAppendPoint(base, timestamp: 400, value: 2), base),
        isTrue,
      );
    });

    test('更早的时间返回原列表', () {
      final base = [_point(100, 1), _point(400, 2)];

      expect(
        identical(
            msxQuotaIndexAppendPoint(base, timestamp: 399, value: 9), base),
        isTrue,
      );
    });

    test('空走势时直接生成第一个点', () {
      final points = msxQuotaIndexAppendPoint(
        const [],
        timestamp: 5,
        value: 3.5,
      );

      expect(points.single.timestamp, 5);
      expect(points.single.value, 3.5);
    });

    test('不改动传入的列表', () {
      final base = [_point(100, 1)];

      msxQuotaIndexAppendPoint(base, timestamp: 200, value: 2);
      msxQuotaIndexAppendPoint(base, timestamp: 100, value: 7);

      expect(base.map((point) => point.value), [1]);
    });
  });

  group('msxQuotaIndexPriceText 点位展示', () {
    test('没有点位时显示 --', () {
      expect(msxQuotaIndexPriceText(null), '--');
    });

    test('补足两位小数并加千分位', () {
      expect(msxQuotaIndexPriceText(Decimal.parse('51966')), '51,966.00');
      expect(msxQuotaIndexPriceText(Decimal.parse('7690.7')), '7,690.70');
      expect(
          msxQuotaIndexPriceText(Decimal.parse('1234567.891')), '1,234,567.89');
    });

    test('第三位小数四舍五入，不截断', () {
      expect(msxQuotaIndexPriceText(Decimal.parse('100.005')), '100.01');
      expect(msxQuotaIndexPriceText(Decimal.parse('100.004')), '100.00');
    });

    test('零和负数也能正常显示', () {
      expect(msxQuotaIndexPriceText(Decimal.zero), '0.00');
      expect(msxQuotaIndexPriceText(Decimal.parse('-12.5')), '-12.50');
    });
  });
}
