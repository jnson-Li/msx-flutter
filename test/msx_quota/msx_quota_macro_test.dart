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

  test('chart ticks use the same bounds as the series', () {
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
    expect(retail.leftTicks, hasLength(5));
    expect(retail.leftTicks.first, '7450.21亿');
    expect(retail.leftTicks.last, '4497.89亿');
    expect(retail.rightTicks.first, '1.11%');
    expect(retail.rightTicks.last, '-0.10%');
    expect(retail.marks, ['2016', '2021', '2026']);
    expect(retail.leftMax, 745021000000);
    expect(retail.leftMin, 449789000000);

    final english = msxQuotaMacroChartData(
      points: group.retail,
      kind: MSXQuotaMacroKind.retail,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(english.leftTicks.first, '745.02B');
    expect(english.leftTicks.last, '449.79B');

    final traditional = msxQuotaMacroChartData(
      points: group.nonfarm,
      kind: MSXQuotaMacroKind.nonfarm,
      style: MSXQuotaMacroAmountStyle.traditionalChinese,
    );
    expect(traditional.leftTicks.first, '10.20萬');
    expect(traditional.leftTicks.last, '-15.60萬');
    expect(traditional.rightTicks.first, '18.70萬');
    expect(traditional.rightTicks.last, '5.80萬');
    expect(traditional.marks, ['2024', '2026']);

    final compact = msxQuotaMacroChartData(
      points: group.nonfarm,
      kind: MSXQuotaMacroKind.nonfarm,
      style: MSXQuotaMacroAmountStyle.compact,
    );
    expect(compact.leftTicks.first, '102.00K');
    expect(compact.rightTicks.first, '187.00K');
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
    expect(chart.leftTicks.first, '3.26%');
    expect(chart.rightTicks.first, '3.40%');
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
