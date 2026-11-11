import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';

import '../msx_console_test_app.dart';

void main() {
  testWidgets('分区卡片展示标题、说明、右侧操作和内容', (tester) async {
    await setUpConsoleTest(tester);
    var tapped = false;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleSectionCard(
          title: '数据总览',
          subtitle: '每 10 分钟刷新',
          trailing: TextButton(
            onPressed: () => tapped = true,
            child: const Text('刷新'),
          ),
          child: const Text('内容'),
        ),
      ),
    );

    expect(find.text('数据总览'), findsOneWidget);
    expect(find.text('每 10 分钟刷新'), findsOneWidget);
    expect(find.text('内容'), findsOneWidget);
    await tester.tap(find.text('刷新'));
    expect(tapped, isTrue);
  });

  testWidgets('没有标题时只展示内容', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      const Scaffold(body: MSXConsoleSectionCard(child: Text('只有内容'))),
    );
    expect(find.text('只有内容'), findsOneWidget);
    expect(find.byType(Row), findsNothing);
  });

  testWidgets('指标卡原样展示数值，有说明回调时才展示图标', (tester) async {
    await setUpConsoleTest(tester);
    var infoTapped = 0;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: Column(
          children: [
            MSXConsoleMetricCard(
              label: '返佣佣金 (USDT)',
              value: '12,486.32',
              onInfoTap: () => infoTapped++,
            ),
            const MSXConsoleMetricCard(label: '直属用户数', value: '548'),
          ],
        ),
      ),
    );

    expect(find.text('12,486.32'), findsOneWidget);
    expect(find.text('548'), findsOneWidget);
    expect(find.byKey(MSXConsoleMetricCard.infoKey), findsOneWidget);
    await tester.tap(find.byKey(MSXConsoleMetricCard.infoKey));
    expect(infoTapped, 1);
  });

  testWidgets('指标卡说明图标紧跟标签文字右侧，不被推到卡片右边缘', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      const Scaffold(
        body: SizedBox(
          width: 300,
          child: MSXConsoleMetricCard(label: '总充值', value: '161', tip: '说明'),
        ),
      ),
    );

    final labelRight = tester.getTopRight(find.text('总充值')).dx;
    final iconRect = tester.getRect(find.byKey(MSXConsoleMetricCard.infoKey));
    final cardRight = tester.getTopRight(find.byType(MSXConsoleMetricCard)).dx;
    expect(iconRect.left, greaterThan(labelRight));
    expect(iconRect.left - labelRight, lessThanOrEqualTo(8));
    expect(cardRight - iconRect.right, greaterThan(100));
  });

  testWidgets('分段附加图标紧跟在对应分段文字右侧，位于该分段内', (tester) async {
    await setUpConsoleTest(tester);
    const suffixKey = Key('segment_suffix');
    var selected = 0;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleSegmented(
          labels: const ['合伙人', '合伙人直客'],
          selectedIndex: 0,
          onChanged: (index) => selected = index,
          suffixes: const {
            1: SizedBox(key: suffixKey, width: 20, height: 20),
          },
        ),
      ),
    );

    final segmentRect =
        tester.getRect(find.byKey(MSXConsoleSegmented.itemKey(1)));
    final labelRight = tester.getTopRight(find.text('合伙人直客')).dx;
    final suffixRect = tester.getRect(find.byKey(suffixKey));
    expect(suffixRect.left, closeTo(labelRight, 0.01));
    expect(suffixRect.right, lessThan(segmentRect.right));
    expect(
      find.descendant(
        of: find.byKey(MSXConsoleSegmented.itemKey(0)),
        matching: find.byKey(suffixKey),
      ),
      findsNothing,
    );

    await tester.tap(find.text('合伙人直客'));
    expect(selected, 1);
  });

  testWidgets('双列网格按两列排布，奇数个时最后一行留空', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      const Scaffold(
        body: MSXConsoleTwoColumnGrid(
          children: [Text('A'), Text('B'), Text('C')],
        ),
      ),
    );
    final a = tester.getTopLeft(find.text('A'));
    final b = tester.getTopLeft(find.text('B'));
    final c = tester.getTopLeft(find.text('C'));
    expect(a.dy, b.dy);
    expect(b.dx, greaterThan(a.dx));
    expect(c.dy, greaterThan(a.dy));
    expect(c.dx, a.dx);
  });
}
