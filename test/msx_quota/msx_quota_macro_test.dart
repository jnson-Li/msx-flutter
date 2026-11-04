import 'dart:async';
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_macro_controller.dart';

void main() {
  test('parses featured numbers, skips bad rows and sorts by month', () {
    final raw = jsonDecode('''
      {
        "us_non_farm": [
          {"date": "2026-09", "previous_amout": 29000, "forecast_amout": 0E-8}
        ],
        "us_retail_sales": [
          {"date": "2026-09", "retail_sales": "745021000000", "mom": 0.77},
          {"date": "2016-07", "retail_sales": 449789000000, "mom": -0.1},
          {"date": "2016-07", "retail_sales": 1, "mom": 9},
          {"date": "", "retail_sales": 1, "mom": 1},
          {"date": "2020-04", "retail_sales": 401028000000}
        ],
        "cpi": [
          {"date": "2026-09", "previous_amout": 0, "forecast_amout": 0.0},
          {"date": "2026-08", "previous_amout": null, "forecast_amout": 1}
        ],
        "pce": "bad"
      }
    ''');

    final group = MSXQuotaMacroGroup.parse(raw);

    expect(group.retail.map((point) => point.date), ['2016-07', '2026-09']);
    expect(group.retail.first.left, Decimal.parse('449789000000'));
    expect(group.retail.first.right, Decimal.parse('-0.1'));
    expect(group.retail.last.left, Decimal.parse('745021000000'));
    expect(group.nonfarm.single.right, Decimal.zero);
    expect(group.cpi.single.left, Decimal.zero);
    expect(group.pce, isEmpty);
  });

  test('missing data object is an empty group and a list is rejected', () {
    final empty = MSXQuotaMacroGroup.parse(null);
    expect(empty.retail, isEmpty);
    expect(empty.cpi, isEmpty);
    expect(empty.nonfarm, isEmpty);
    expect(empty.pce, isEmpty);
    expect(() => MSXQuotaMacroGroup.parse(const []), throwsFormatException);
  });

  test('repository posts the public featured path and reads data', () async {
    final calls = <String>[];
    final repo = MSXQuotaMacroRepository(
      post: ({required String path}) {
        calls.add(path);
        return Future.value({
          'us_retail_sales': [
            {'date': '2026-09', 'retail_sales': 1, 'mom': 0.77},
          ],
        });
      },
    );

    final group = await repo.fetchFeatured();

    expect(calls, ['/ex/spot/market/public/macro/featured']);
    expect(group.retail.single.right, Decimal.parse('0.77'));
    expect(group.cpi, isEmpty);
  });

  test('chart ticks use uniform steps and the same bounds as the series', () {
    final group = MSXQuotaMacroGroup.parse({
      'us_retail_sales': [
        {'date': '2016-07', 'retail_sales': 449789000000, 'mom': -0.1},
        {'date': '2021-01', 'retail_sales': 500000000000, 'mom': 1.11},
        {'date': '2026-09', 'retail_sales': 745021000000, 'mom': 0.77},
      ],
      'us_non_farm': [
        {'date': '2024-01', 'previous_amout': 102000, 'forecast_amout': 187000},
        {'date': '2026-02', 'previous_amout': -156000, 'forecast_amout': 58000},
      ],
    });

    final retail = msxQuotaMacroChartData(
      points: group.retail,
      kind: MSXQuotaMacroKind.retail,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    expect(retail.leftTicks, [
      '8000亿',
      '7000亿',
      '6000亿',
      '5000亿',
      '4000亿',
    ]);
    expect(retail.rightTicks, ['3%', '2%', '1%', '0%', '-1%']);
    expect(retail.marks, ['2016', '2021', '2026']);
    expect(retail.leftSeries, [
      449789000000,
      500000000000,
      745021000000,
    ]);
    expect(retail.leftMax, 800000000000);
    expect(retail.leftMin, 400000000000);
    expect(retail.rightMax, 3);
    expect(retail.rightMin, -1);

    final english = msxQuotaMacroChartData(
      points: group.retail,
      kind: MSXQuotaMacroKind.retail,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(english.leftTicks.first, '800B');
    expect(english.leftTicks.last, '400B');

    final traditional = msxQuotaMacroChartData(
      points: group.nonfarm,
      kind: MSXQuotaMacroKind.nonfarm,
      style: MSXQuotaMacroAmountStyle.traditionalChinese,
    );
    expect(traditional.leftTicks, ['200K', '100K', '0K', '-100K', '-200K']);
    expect(traditional.rightTicks, isEmpty);
    expect(traditional.rightMin, traditional.leftMin);
    expect(traditional.rightMax, traditional.leftMax);
    expect(traditional.marks, ['2024', '2026']);

    final compact = msxQuotaMacroChartData(
      points: group.nonfarm,
      kind: MSXQuotaMacroKind.nonfarm,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(compact.leftTicks.first, '200K');
    expect(compact.rightTicks, isEmpty);
  });

  test('same-year months keep the full date on the axis', () {
    final chart = msxQuotaMacroChartData(
      points: MSXQuotaMacroGroup.parse({
        'cpi': [
          {'date': '2026-03', 'previous_amout': 3.26, 'forecast_amout': 3.4},
          {'date': '2026-02', 'previous_amout': 2.41, 'forecast_amout': 2.4},
        ],
      }).cpi,
      kind: MSXQuotaMacroKind.cpi,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );

    expect(chart.marks, ['2026-02', '2026-03']);
    expect(chart.leftTicks, ['+5%', '+4%', '+3%', '+2%', '+1%']);
    expect(chart.rightTicks, isEmpty);
    expect(chart.leftMax, 5);
    expect(chart.leftMin, 1);
    expect(chart.rightMin, chart.leftMin);
    expect(chart.rightMax, chart.leftMax);
  });

  test('axis stays near the data instead of jumping to the next 1/2/5 step',
      () {
    final cpi = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2020-01',
          left: Decimal.parse('0.2'),
          right: Decimal.parse('0.2'),
        ),
        MSXQuotaMacroPoint(
          date: '2024-06',
          left: Decimal.parse('9.4'),
          right: Decimal.parse('9.4'),
        ),
      ],
      kind: MSXQuotaMacroKind.cpi,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    // 对照设计稿：步长 2，最高值不到 10% 时顶部是 +10%，数据贴着 0% 时下沿多留一档到 -2%。
    expect(
      cpi.leftTicks,
      ['+10%', '+8%', '+6%', '+4%', '+2%', '0%', '-2%'],
    );
    expect(cpi.leftTicks, isNot(contains('+20%')));
    expect(cpi.leftMax, 10);
    expect(cpi.leftMin, -2);

    final nonfarm = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2024-01',
          left: Decimal.parse('380000'),
          right: Decimal.parse('100000'),
        ),
        MSXQuotaMacroPoint(
          date: '2025-06',
          left: Decimal.parse('-150000'),
          right: Decimal.parse('50000'),
        ),
      ],
      kind: MSXQuotaMacroKind.nonfarm,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    expect(
      nonfarm.leftTicks,
      ['400K', '300K', '200K', '100K', '0K', '-100K', '-200K'],
    );
    expect(nonfarm.leftTicks, isNot(contains('600K')));
    expect(nonfarm.leftMax, 400000);
    expect(nonfarm.leftMin, -200000);
    expect(nonfarm.rightTicks, isEmpty);
  });

  test('retail axes pick their own steps and tick counts', () {
    final retail = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2016-01',
          left: Decimal.parse('449789000000'),
          right: Decimal.parse('-16.4'),
        ),
        MSXQuotaMacroPoint(
          date: '2020-04',
          left: Decimal.parse('401028000000'),
          right: Decimal.parse('19.7'),
        ),
        MSXQuotaMacroPoint(
          date: '2026-09',
          left: Decimal.parse('778000000000'),
          right: Decimal.parse('0.4'),
        ),
      ],
      kind: MSXQuotaMacroKind.retail,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    // 左轴步长 1000 亿，最低值 4010 亿贴着 4000 亿，下沿多留一档到 3000 亿。
    // 右轴步长 10，两侧刻度个数不用一致，右轴正数不带 +。
    expect(
      retail.leftTicks,
      ['8000亿', '7000亿', '6000亿', '5000亿', '4000亿', '3000亿'],
    );
    expect(retail.rightTicks, ['30%', '20%', '10%', '0%', '-10%', '-20%']);
    expect(retail.leftMax, 800000000000);
    expect(retail.leftMin, 300000000000);
    expect(retail.rightMax, 30);
    expect(retail.rightMin, -20);
  });

  test('percent axis uses integers and keeps 0.58 inside the scale', () {
    final flat = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2024-01',
          left: Decimal.parse('0.58'),
          right: Decimal.parse('0.58'),
        ),
      ],
      kind: MSXQuotaMacroKind.pce,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    expect(flat.leftTicks, ['+4%', '+3%', '+2%', '+1%', '0%']);
    expect(flat.rightTicks, isEmpty);
    expect(flat.leftMin, 0);
    expect(flat.leftMax, 4);
    expect(flat.marks, ['2024']);

    final ranged = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2024-01',
          left: Decimal.parse('0.58'),
          right: Decimal.parse('0.58'),
        ),
        MSXQuotaMacroPoint(
          date: '2025-01',
          left: Decimal.zero,
          right: Decimal.parse('1.16'),
        ),
      ],
      kind: MSXQuotaMacroKind.cpi,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(ranged.leftTicks, ['+3%', '+2%', '+1%', '0%', '-1%']);
    expect(ranged.rightTicks, isEmpty);
    expect(ranged.leftMin, -1);
    expect(ranged.leftMax, 3);
    expect(ranged.marks, ['2024', '2025']);
  });

  test('pce hides zero observations while cpi keeps them', () {
    final points = [
      MSXQuotaMacroPoint(
        date: '2024-01',
        left: Decimal.zero,
        right: Decimal.zero,
      ),
      MSXQuotaMacroPoint(
        date: '2024-02',
        left: Decimal.parse('2.5'),
        right: Decimal.parse('2.4'),
      ),
    ];
    final pce = msxQuotaMacroChartData(
      points: points,
      kind: MSXQuotaMacroKind.pce,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(pce.leftSeries[0].isNaN, isTrue);
    expect(pce.rightSeries[0].isNaN, isTrue);
    expect(pce.leftSeries[1], 2.5);
    expect(pce.rightSeries[1], 2.4);

    final cpi = msxQuotaMacroChartData(
      points: points,
      kind: MSXQuotaMacroKind.cpi,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    // CPI 实际值为 0 仍然绘制；预测值为 0 不绘制。
    expect(cpi.leftSeries[0], 0);
    expect(cpi.rightSeries[0].isNaN, isTrue);
    expect(cpi.rightSeries[1], 2.4);
  });

  test('预测值为 0 时 CPI、非农曲线不绘制该点且弹窗不显示该项', () {
    final points = [
      MSXQuotaMacroPoint(
        date: '2024-01',
        left: Decimal.parse('3'),
        right: Decimal.zero,
      ),
      MSXQuotaMacroPoint(
        date: '2024-02',
        left: Decimal.parse('3.1'),
        right: Decimal.parse('3.2'),
      ),
    ];
    for (final kind in [MSXQuotaMacroKind.cpi, MSXQuotaMacroKind.nonfarm]) {
      final data = msxQuotaMacroChartData(
        points: points,
        kind: kind,
        style: MSXQuotaMacroAmountStyle.compact,
      );
      expect(data.rightSeries[0].isNaN, isTrue, reason: '$kind');
      expect(data.leftSeries[0], 3, reason: '$kind');
      expect(data.tips[0].right, isNull, reason: '$kind');
      expect(data.tips[0].left, isNotNull, reason: '$kind');
      expect(data.rightSeries[1], 3.2, reason: '$kind');
      expect(data.tips[1].right, isNotNull, reason: '$kind');
    }

    // 零售右侧是环比，0 是有效值，保持显示。
    final retail = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2024-01',
          left: Decimal.parse('100000000'),
          right: Decimal.zero,
        ),
      ],
      kind: MSXQuotaMacroKind.retail,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(retail.rightSeries.single, 0);
    expect(retail.tips.single.right, '0.00%');
  });

  test('tooltip texts use axis units with two decimals', () {
    final retail = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2019-09',
          left: Decimal.parse('509282000000'),
          right: Decimal.parse('-0.64'),
        ),
      ],
      kind: MSXQuotaMacroKind.retail,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    expect(retail.tips.single.date, '2019-09');
    expect(retail.tips.single.left, '5092.82亿');
    expect(retail.tips.single.right, '-0.64%');

    final nonfarm = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2025-06',
          left: Decimal.parse('-150000'),
          right: Decimal.parse('50500'),
        ),
      ],
      kind: MSXQuotaMacroKind.nonfarm,
      style: MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    expect(nonfarm.tips.single.left, '-150.00K');
    expect(nonfarm.tips.single.right, '50.50K');

    // PCE 为 0 的线没有弹窗数据，其余线保留。
    final pce = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2024-01',
          left: Decimal.zero,
          right: Decimal.parse('2.456'),
        ),
      ],
      kind: MSXQuotaMacroKind.pce,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(pce.tips.single.left, isNull);
    expect(pce.tips.single.right, '+2.46%');

    // CPI 带正负号：正数 `+`、负数 `-`，舍入后为 0 不带符号。
    final cpi = msxQuotaMacroChartData(
      points: [
        MSXQuotaMacroPoint(
          date: '2024-01',
          left: Decimal.parse('3.26'),
          right: Decimal.parse('-0.64'),
        ),
        MSXQuotaMacroPoint(
          date: '2024-02',
          left: Decimal.zero,
          right: Decimal.parse('0.004'),
        ),
      ],
      kind: MSXQuotaMacroKind.cpi,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(cpi.tips[0].left, '+3.26%');
    expect(cpi.tips[0].right, '-0.64%');
    expect(cpi.tips[1].left, '0.00%');
    expect(cpi.tips[1].right, '0.00%');
  });

  test('amount style follows the page locale', () {
    expect(
      msxQuotaMacroAmountStyle(const Locale('zh', 'CN')),
      MSXQuotaMacroAmountStyle.simplifiedChinese,
    );
    expect(
      msxQuotaMacroAmountStyle(const Locale('zh', 'TW')),
      MSXQuotaMacroAmountStyle.traditionalChinese,
    );
    expect(
      msxQuotaMacroAmountStyle(const Locale('en')),
      MSXQuotaMacroAmountStyle.compact,
    );
  });

  test('controller keeps the newer featured response', () async {
    final source = _GateSource();
    final reports = <String>[];
    final controller = MSXQuotaMacroController(
      source: source,
      onError: (message, _) => reports.add(message),
    );
    var notified = 0;
    controller.addListener(() => notified++);

    final first = controller.reload();
    final second = controller.reload();
    source.complete(1, {
      'cpi': [
        {'date': '2026-03', 'previous_amout': 3.26, 'forecast_amout': 3.4},
      ],
    });
    await second;
    source.complete(0, {
      'cpi': [
        {'date': '2026-02', 'previous_amout': 2.41, 'forecast_amout': 2.4},
      ],
    });
    await first;

    expect(controller.group?.cpi.single.date, '2026-03');
    expect(controller.failed, isFalse);
    expect(reports, isEmpty);

    final failed = controller.reload();
    source.fail(2);
    await failed;
    expect(controller.failed, isTrue);
    expect(controller.group, isNull);
    expect(reports, ['宏观数据加载失败 type=StateError']);

    final pending = controller.reload();
    final before = notified;
    controller.dispose();
    source.complete(3, const {});
    await pending;
    expect(notified, before);
  });
}

class _GateSource implements MSXQuotaMacroSource {
  final List<Completer<MSXQuotaMacroGroup>> _gates = [];

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() {
    final gate = Completer<MSXQuotaMacroGroup>();
    _gates.add(gate);
    return gate.future;
  }

  void complete(int index, Map<String, dynamic> raw) {
    _gates[index].complete(MSXQuotaMacroGroup.parse(raw));
  }

  void fail(int index) {
    _gates[index].completeError(StateError('macro'));
  }
}
