import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';

MSXQuotaMacroPoint _point(String date, String left, String right) {
  return MSXQuotaMacroPoint(
    date: date,
    left: Decimal.parse(left),
    right: Decimal.parse(right),
  );
}

void main() {
  group('宏观金额单位', () {
    test('繁体零售金额用億，环比仍是百分号', () {
      final chart = msxQuotaMacroChartData(
        points: [
          _point('2016-01', '449789000000', '-0.1'),
          _point('2026-09', '745021000000', '0.77'),
        ],
        kind: MSXQuotaMacroKind.retail,
        style: MSXQuotaMacroAmountStyle.traditionalChinese,
      );

      expect(chart.leftTicks, ['8000億', '7000億', '6000億', '5000億', '4000億']);
      expect(chart.leftTicks, isNot(contains('8000亿')));
      expect(chart.rightTicks, ['2%', '1%', '0%', '-1%', '-2%']);
      expect(chart.tips.map((tip) => tip.left), ['4497.89億', '7450.21億']);
      expect(chart.tips.map((tip) => tip.right), ['-0.10%', '0.77%']);
    });

    test('英文金额按最大绝对值选择 M、K 或原值', () {
      final millions = msxQuotaMacroChartData(
        points: [
          _point('2020-01', '2500000', '1'),
          _point('2024-01', '8500000', '2'),
        ],
        kind: MSXQuotaMacroKind.retail,
        style: MSXQuotaMacroAmountStyle.compact,
      );
      final thousands = msxQuotaMacroChartData(
        points: [
          _point('2020-01', '25000', '1'),
          _point('2024-01', '80000', '2'),
        ],
        kind: MSXQuotaMacroKind.retail,
        style: MSXQuotaMacroAmountStyle.compact,
      );
      final small = msxQuotaMacroChartData(
        points: [
          _point('2020-01', '20', '1'),
          _point('2024-01', '80', '2'),
        ],
        kind: MSXQuotaMacroKind.retail,
        style: MSXQuotaMacroAmountStyle.compact,
      );

      expect(millions.leftTicks, ['10M', '8M', '6M', '4M', '2M']);
      expect(millions.tips.first.left, '2.50M');
      expect(thousands.leftTicks, ['100K', '80K', '60K', '40K', '20K']);
      expect(thousands.tips.last.left, '80.00K');
      expect(small.leftTicks, ['100', '80', '60', '40', '20', '0']);
      expect(small.tips.first.left, '20.00');
    });

    test('空列表给出空刻度和空走势，不抛异常', () {
      final chart = msxQuotaMacroChartData(
        points: const [],
        kind: MSXQuotaMacroKind.cpi,
        style: MSXQuotaMacroAmountStyle.simplifiedChinese,
      );

      expect(chart.leftSeries, isEmpty);
      expect(chart.rightSeries, isEmpty);
      expect(chart.leftTicks, isEmpty);
      expect(chart.rightTicks, isEmpty);
      expect(chart.marks, isEmpty);
      expect(chart.tips, isEmpty);
      expect(chart.leftMin, 0);
      expect(chart.leftMax, 0);
    });

    test('只有一个月份时横轴只留年份，纵轴仍扩出刻度', () {
      final chart = msxQuotaMacroChartData(
        points: [_point('2024-06', '3.2', '3.1')],
        kind: MSXQuotaMacroKind.cpi,
        style: MSXQuotaMacroAmountStyle.compact,
      );

      expect(chart.marks, ['2024']);
      expect(chart.leftTicks, ['+5%', '+4%', '+3%', '+2%', '+1%']);
      expect(chart.rightTicks, isEmpty);
      expect(chart.tips.single.left, '+3.20%');
      expect(chart.tips.single.right, '+3.10%');
      expect(chart.leftMin, isNot(chart.leftMax));
    });

    test('极大金额仍能算出刻度，不抛异常', () {
      final chart = msxQuotaMacroChartData(
        points: [
          _point('2020-01', '1e40', '1'),
          _point('2024-01', '2e40', '2'),
        ],
        kind: MSXQuotaMacroKind.retail,
        style: MSXQuotaMacroAmountStyle.compact,
      );

      expect(chart.leftTicks, isNotEmpty);
      expect(chart.leftTicks.every((tick) => tick.endsWith('B')), isTrue);
      expect(chart.leftMax, greaterThan(chart.leftMin));
    });
  });

  group('宏观语言和解析边界', () {
    test('繁体地区用億，简体和无地区的中文用亿，非中文用缩写', () {
      expect(
        msxQuotaMacroAmountStyle(const Locale('zh', 'HK')),
        MSXQuotaMacroAmountStyle.traditionalChinese,
      );
      expect(
        msxQuotaMacroAmountStyle(const Locale('zh', 'hk')),
        MSXQuotaMacroAmountStyle.traditionalChinese,
      );
      expect(
        msxQuotaMacroAmountStyle(const Locale('zh', 'MO')),
        MSXQuotaMacroAmountStyle.traditionalChinese,
      );
      expect(
        msxQuotaMacroAmountStyle(const Locale('zh')),
        MSXQuotaMacroAmountStyle.simplifiedChinese,
      );
      expect(
        msxQuotaMacroAmountStyle(const Locale('zh', 'Hant')),
        MSXQuotaMacroAmountStyle.simplifiedChinese,
      );
      expect(
        msxQuotaMacroAmountStyle(
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        ),
        MSXQuotaMacroAmountStyle.simplifiedChinese,
      );
      expect(
        msxQuotaMacroAmountStyle(const Locale('ZH', 'tw')),
        MSXQuotaMacroAmountStyle.compact,
      );
    });

    test('缺数字、空日期、非列表分组被跳过，数字日期和泛型 Map 保留', () {
      final group = MSXQuotaMacroGroup.parse({
        'cpi': [
          {'date': '', 'previous_amout': '1', 'forecast_amout': '1'},
          {'date': 202609, 'previous_amout': '', 'forecast_amout': '1'},
          {'date': 202608, 'previous_amout': '3.2', 'forecast_amout': '3.1'},
          {
            'date': '2026-07',
            'previous_amout': ' 2.5 ',
            'forecast_amout': 'bad'
          },
          {
            'date': '2026-06',
            'previous_amout': double.nan,
            'forecast_amout': 1
          },
        ],
        'pce': {'date': '2026-01', 'previous_amout': 1, 'forecast_amout': 1},
        'us_non_farm': 'nope',
      });
      final generic = MSXQuotaMacroGroup.parse(<dynamic, dynamic>{
        'cpi': [
          {'date': '2024-01', 'previous_amout': 1, 'forecast_amout': 2},
        ],
      });

      expect(group.cpi.map((point) => point.date), ['202608']);
      expect(group.cpi.single.left, Decimal.parse('3.2'));
      expect(group.pce, isEmpty);
      expect(group.nonfarm, isEmpty);
      expect(generic.cpi.single.date, '2024-01');
      expect(generic.cpi.single.right, Decimal.parse('2'));
    });
  });
}
