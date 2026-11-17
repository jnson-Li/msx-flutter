import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';

void main() {
  group('msxQuotaCelebrityRateText 舍入边界', () {
    test('小于半分的正负值四舍五入后仍保留原来的符号', () {
      // 当前展示：绝对值先四舍五入，符号再按原始值判断。
      expect(msxQuotaCelebrityRateText(Decimal.parse('-0.001')), '-0.00%');
      expect(msxQuotaCelebrityRateText(Decimal.parse('-0.004')), '-0.00%');
      expect(msxQuotaCelebrityRateText(Decimal.parse('0.004')), '+0.00%');
    });

    test('半分及以上进位到 0.01', () {
      expect(msxQuotaCelebrityRateText(Decimal.parse('0.005')), '+0.01%');
      expect(msxQuotaCelebrityRateText(Decimal.parse('-0.005')), '-0.01%');
      expect(msxQuotaCelebrityRateText(Decimal.parse('64.135')), '+64.14%');
    });
  });

  group('MSXQuotaCelebrity.tryParse 类型边界', () {
    test('id 为小数时截断成整数，收益支持 JSON 数字和科学计数', () {
      final truncated = MSXQuotaCelebrity.tryParse({
        'id': 5.7,
        'name': '小数',
        'rate_250d': 64.13,
      });
      final tiny = MSXQuotaCelebrity.tryParse({
        'id': 5.9,
        'rate_250d': 1e-7,
      });

      expect(truncated?.id, 5);
      expect(truncated?.rate250d, Decimal.parse('64.13'));
      expect(tiny?.id, 5);
      expect(tiny?.rate250d, Decimal.parse('0.0000001'));
    });

    test('id 和收益两侧空白会被去掉，1.0 当成 1', () {
      final item = MSXQuotaCelebrity.tryParse({
        'id': ' 8 ',
        'name': ' 空格 ',
        'rate_250d': ' 1.2 ',
      });
      final whole = MSXQuotaCelebrity.tryParse({'id': 1.0, 'name': '整'});

      expect(item?.id, 8);
      expect(item?.name, '空格');
      expect(item?.rate250d, Decimal.parse('1.2'));
      expect(whole?.id, 1);
    });

    test('负数 id、布尔收益和泛型 Map 按各自规则处理', () {
      expect(MSXQuotaCelebrity.tryParse({'id': -3, 'name': '负'}), isNull);
      expect(MSXQuotaCelebrity.tryParse({'id': 0.4, 'name': '零'}), isNull);
      expect(
        MSXQuotaCelebrity.tryParse({'id': 2, 'rate_250d': true})?.rate250d,
        isNull,
      );
      expect(
        MSXQuotaCelebrity.tryParse({'id': 2, 'rate_250d': null})?.rate250d,
        isNull,
      );

      final raw = <dynamic, dynamic>{'id': 4, 'name': 'map', 'rate_250d': '3'};
      expect(MSXQuotaCelebrity.tryParse(raw)?.id, 4);
      expect(MSXQuotaCelebrity.tryParse(raw)?.rate250d, Decimal.parse('3'));
    });

    test('泛型 Map 的分页响应也能解析并去重', () {
      final raw = <dynamic, dynamic>{
        'list': [
          {'id': 4, 'name': '第一条', 'rate_250d': '3'},
          {'id': 4, 'name': '重复'},
        ],
      };

      final items = MSXQuotaCelebrity.parseList(raw);

      expect(items.single.name, '第一条');
    });
  });

  group('MSXQuotaCelebrityChartPoint.tryParse', () {
    test('缺少涨跌幅或涨跌幅非法的点丢掉，日期可以缺失', () {
      final chart = MSXQuotaCelebrityChart.parse({
        'points': [
          {'date': null, 'change_rate': null},
          {'change_rate': '1.5'},
          {'date': '2025-01', 'change_rate': 2.5},
          {'date': '2025-02', 'change_rate': '  '},
          {'date': '2025-03', 'change_rate': '1e-7'},
          'bad',
        ],
      });

      expect(
          chart.points.map((point) => point.date), ['', '2025-01', '2025-03']);
      expect(chart.points.map((point) => point.changeRate), [
        Decimal.parse('1.5'),
        Decimal.parse('2.5'),
        Decimal.parse('0.0000001'),
      ]);
    });

    test('points 不是列表时曲线为空', () {
      expect(MSXQuotaCelebrityChart.parse({'points': 'bad'}).points, isEmpty);
    });
  });
}
