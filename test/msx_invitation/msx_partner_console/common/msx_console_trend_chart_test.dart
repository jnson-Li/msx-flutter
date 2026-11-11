import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_trend_axis.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_trend_chart.dart';

import '../msx_console_test_app.dart';

final _dates = List.generate(30, (i) => DateTime(2026, 9, 27 + i));

MSXConsoleTrendData _data({String peak = '182000'}) => MSXConsoleTrendData(
      dates: _dates,
      series: [
        MSXConsoleTrendSeries(
          name: '总交易额',
          total: '1,730,782',
          values: List.generate(30, (i) => i == 29 ? peak : '60000'),
        ),
        MSXConsoleTrendSeries(
          name: '合伙人交易额',
          total: '1,248,632',
          values: List.filled(30, '40000'),
        ),
        MSXConsoleTrendSeries(
          name: '直客交易额',
          total: '482,150',
          values: List.filled(30, '12000.5'),
        ),
      ],
    );

void main() {
  group('Y 轴刻度', () {
    test('按 4 段取不小于最大值的整齐刻度', () {
      final axis = MSXConsoleTrendAxis.fromValues(['182000', '60000']);
      expect(axis.step, Decimal.fromInt(50000));
      expect(axis.labels, ['0', '50K', '100K', '150K', '200K']);
    });

    test('全部为 0 或非法时使用 0~4 的默认刻度', () {
      final axis = MSXConsoleTrendAxis.fromValues(['0', 'abc', '']);
      expect(axis.labels, ['0', '1', '2', '3', '4']);
    });

    test('小数和极小值刻度保持精确，不出现浮点误差', () {
      final axis = MSXConsoleTrendAxis.fromValues(['0.3']);
      expect(axis.step, Decimal.parse('0.1'));
      expect(axis.labels, ['0', '0.1', '0.2', '0.3', '0.4']);
    });

    test('取整规则覆盖 1、2、2.5、5、10 倍', () {
      expect(MSXConsoleTrendAxis.niceCeil(Decimal.parse('1')), Decimal.one);
      expect(MSXConsoleTrendAxis.niceCeil(Decimal.parse('1.2')),
          Decimal.fromInt(2));
      expect(MSXConsoleTrendAxis.niceCeil(Decimal.parse('2.2')),
          Decimal.parse('2.5'));
      expect(
          MSXConsoleTrendAxis.niceCeil(Decimal.parse('3')), Decimal.fromInt(5));
      expect(MSXConsoleTrendAxis.niceCeil(Decimal.parse('6')),
          Decimal.fromInt(10));
    });

    test('紧凑格式支持 K、M、B 并保留最多两位小数', () {
      expect(MSXConsoleTrendAxis.formatCompact(Decimal.parse('999')), '999');
      expect(MSXConsoleTrendAxis.formatCompact(Decimal.parse('2500')), '2.5K');
      expect(
          MSXConsoleTrendAxis.formatCompact(Decimal.parse('1250000')), '1.25M');
      expect(
          MSXConsoleTrendAxis.formatCompact(Decimal.parse('3000000000')), '3B');
    });
  });

  test('日期刻度最多 4 个，包含首尾', () {
    final ticks = MSXConsoleTrendChart.dateTicks(_dates);
    expect(ticks.length, 4);
    expect(ticks.first, DateTime(2026, 9, 27));
    expect(ticks.last, DateTime(2026, 10, 26));
    expect(MSXConsoleTrendChart.dateTicks(_dates.sublist(0, 2)).length, 2);
  });

  testWidgets('卡片展示标题、周期、图例合计和日期刻度，点击周期回调', (tester) async {
    await setUpConsoleTest(tester);
    var periodTaps = 0;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: MSXConsoleTrendCard(
            title: '下级交易额 (USDT)',
            periodLabel: '近30天',
            onPeriodTap: () => periodTaps++,
            data: _data(),
          ),
        ),
      ),
    );
    final l10n = consoleL10n(tester);

    expect(find.text('下级交易额 (USDT)'), findsOneWidget);
    expect(find.text(l10n.partner_console_stat_period), findsOneWidget);
    expect(find.text('1,730,782'), findsOneWidget);
    expect(find.text('直客交易额'), findsOneWidget);
    expect(find.text('09/27'), findsOneWidget);
    expect(find.text('10/26'), findsOneWidget);
    expect(find.text('200K'), findsOneWidget);

    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData.length, 3);
    expect(chart.data.maxY, 200000);
    expect(chart.data.lineBarsData[2].spots.first.y, 12000.5);

    await tester.tap(find.byKey(MSXConsoleTrendCard.periodKey));
    expect(periodTaps, 1);
  });

  group('图例点击切换曲线', () {
    List<bool> shown(WidgetTester tester) => tester
        .widget<LineChart>(find.byType(LineChart))
        .data
        .lineBarsData
        .map((bar) => bar.show)
        .toList();

    Future<void> pumpChart(WidgetTester tester, MSXConsoleTrendData data) =>
        pumpConsoleApp(
          tester,
          Scaffold(body: MSXConsoleTrendChart(data: data)),
        );

    testWidgets('点击图例隐藏对应曲线并置灰，再点恢复，Y 轴不变', (tester) async {
      await setUpConsoleTest(tester);
      await pumpChart(tester, _data());
      expect(shown(tester), [true, true, true]);

      await tester.tap(find.byKey(MSXConsoleTrendChart.legendKey(1)));
      await tester.pump();
      expect(shown(tester), [true, false, true]);
      expect(
        find.ancestor(
          of: find.text('合伙人交易额'),
          matching: find.byType(Opacity),
        ),
        findsOneWidget,
      );
      final chart = tester.widget<LineChart>(find.byType(LineChart));
      expect(chart.data.maxY, 200000);
      expect(chart.data.lineBarsData[1].spots.first.y, 40000);

      await tester.tap(find.byKey(MSXConsoleTrendChart.legendKey(0)));
      await tester.tap(find.byKey(MSXConsoleTrendChart.legendKey(2)));
      await tester.pump();
      expect(shown(tester), [false, false, false]);
      expect(
          tester.widget<LineChart>(find.byType(LineChart)).data.maxY, 200000);

      await tester.tap(find.byKey(MSXConsoleTrendChart.legendKey(1)));
      await tester.pump();
      expect(shown(tester), [false, true, false]);
      expect(
        find.ancestor(
          of: find.text('合伙人交易额'),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('同周期数据刷新保留隐藏状态，切换周期后恢复全部曲线', (tester) async {
      await setUpConsoleTest(tester);
      await pumpChart(tester, _data());
      await tester.tap(find.byKey(MSXConsoleTrendChart.legendKey(2)));
      await tester.pump();
      expect(shown(tester), [true, true, false]);

      // 外层刷新重建数据对象，日期相同
      await pumpChart(tester, _data(peak: '190000'));
      expect(shown(tester), [true, true, false]);

      // 切换为近 7 天，日期序列变化
      final week = _dates.sublist(0, 7);
      await pumpChart(
        tester,
        MSXConsoleTrendData(
          dates: week,
          series: [
            for (final name in ['总交易额', '合伙人交易额', '直客交易额'])
              MSXConsoleTrendSeries(
                name: name,
                total: '0',
                values: List.filled(7, '1'),
              ),
          ],
        ),
      );
      expect(shown(tester), [true, true, true]);
    });
  });
}
