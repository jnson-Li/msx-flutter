import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_widget/msx_trade_kline_slot.dart';

// 用本地探针替代网络图表，检查真实入口的挂载、默认收起和销毁行为。
class ChartProbe extends StatefulWidget {
  const ChartProbe(
      {super.key, required this.initiallyOpen, required this.onDispose});
  final bool initiallyOpen;
  final VoidCallback onDispose;
  @override
  State<ChartProbe> createState() => _ChartProbeState();
}

class _ChartProbeState extends State<ChartProbe> {
  late bool open = widget.initiallyOpen;
  @override
  void didUpdateWidget(covariant ChartProbe oldWidget) {
    super.didUpdateWidget(oldWidget);
    open = widget.initiallyOpen;
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => setState(() => open = !open),
        child: Text(open ? 'chart-open' : 'chart-closed'),
      );
}

void main() {
  for (final position in MSXJCMiniKlinePosition.values) {
    testWidgets('内屏覆盖 $position 偏好只挂载一份完整图表，折叠恢复原偏好', (tester) async {
      var wide = true;
      var builds = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Column(
                children: [
                  for (final slot in [
                    MSXJCMiniKlinePosition.top,
                    MSXJCMiniKlinePosition.bottom,
                  ])
                    MSXTradeKlineSlot(
                      expandedTrading: wide,
                      position: position,
                      slot: slot,
                      builder: (open) {
                        builds++;
                        return Text(open ? 'full' : 'compact');
                      },
                    ),
                ],
              );
            },
          ),
        ),
      );
      expect(find.text('full'), findsOneWidget);
      expect(builds, 1);
      update(() => wide = false);
      await tester.pump();
      expect(find.text('full'), findsNothing);
      expect(
        find.text('compact'),
        position == MSXJCMiniKlinePosition.bottom
            ? findsOneWidget
            : findsNothing,
      );
    });
  }
  var disposed = 0;
  Widget host(
    MSXJCMiniKlinePosition position, {
    bool expanded = false,
    bool enabled = true,
  }) {
    return MaterialApp(
      home: Column(
        children: [
          for (final slot in [
            MSXJCMiniKlinePosition.top,
            MSXJCMiniKlinePosition.bottom,
          ])
            MSXTradeKlineSlot(
              position: position,
              slot: slot,
              expanded: expanded,
              enabled: enabled,
              builder: (initiallyOpen) => ChartProbe(
                key: ValueKey(slot),
                initiallyOpen: initiallyOpen,
                onDispose: () => disposed++,
              ),
            ),
        ],
      ),
    );
  }

  setUp(() => disposed = 0);

  // 页面按钮决定开合；底部收起时保留标题入口，顶部收起时隐藏入口。
  for (final position in [
    MSXJCMiniKlinePosition.top,
    MSXJCMiniKlinePosition.bottom,
  ]) {
    testWidgets('$position 默认收起，页面控制展开/收起并释放图表', (tester) async {
      await tester.pumpWidget(host(position));
      expect(
        find.byType(ChartProbe),
        position == MSXJCMiniKlinePosition.bottom
            ? findsOneWidget
            : findsNothing,
      );
      await tester.pumpWidget(host(position, expanded: true));
      expect(find.text('chart-open'), findsOneWidget);
      await tester.pumpWidget(host(position, expanded: true));
      expect(disposed, 0);
      await tester.pumpWidget(host(position, expanded: false));
      expect(
        find.byType(ChartProbe),
        position == MSXJCMiniKlinePosition.bottom
            ? findsOneWidget
            : findsNothing,
      );
      expect(disposed, position == MSXJCMiniKlinePosition.top ? 1 : 0);
    });
  }

  testWidgets('切换位置仅保留一个图表，不展示忽略展开请求', (tester) async {
    await tester.pumpWidget(host(MSXJCMiniKlinePosition.top, expanded: true));
    await tester.pumpWidget(
      host(MSXJCMiniKlinePosition.bottom, expanded: true),
    );
    expect(
      find.byKey(const ValueKey(MSXJCMiniKlinePosition.top)),
      findsNothing,
    );
    expect(find.text('chart-open'), findsOneWidget);
    expect(disposed, 1);
    await tester.pumpWidget(host(MSXJCMiniKlinePosition.none, expanded: true));
    expect(find.byType(ChartProbe), findsNothing);
    expect(disposed, 2);
  });

  testWidgets('市场不可用时不挂载图表', (tester) async {
    for (final position in MSXJCMiniKlinePosition.values) {
      await tester.pumpWidget(host(position, enabled: false, expanded: true));
      expect(find.byType(ChartProbe), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('底部图表固定在滚动列表下方', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 300,
            child: Column(
              children: [
                const Expanded(
                  child: SingleChildScrollView(
                    child: ColoredBox(
                      color: Colors.white,
                      child: SizedBox(width: double.infinity, height: 500),
                    ),
                  ),
                ),
                MSXTradeKlineSlot(
                  position: MSXJCMiniKlinePosition.bottom,
                  slot: MSXJCMiniKlinePosition.bottom,
                  expanded: true,
                  builder: (_) =>
                      const SizedBox(key: ValueKey('bottom-chart'), height: 40),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chart = find.byKey(const ValueKey('bottom-chart'));
    final oldChartTop = tester.getTopLeft(chart).dy;
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      greaterThan(0),
    );
    expect(tester.getTopLeft(chart).dy, oldChartTop);
    expect(tester.takeException(), isNull);
  });
}
