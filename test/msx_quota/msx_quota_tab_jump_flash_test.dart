import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  Future<_Probe> pumpHost(WidgetTester tester) async {
    final probe = _Probe();
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.dark(),
        child: MaterialApp(home: Scaffold(body: _Host(probe: probe))),
      ),
    );
    return probe;
  }

  testWidgets('非相邻 Tab 程序切换时，中间 Tab 不会被临时选中', (tester) async {
    final probe = await pumpHost(tester);

    // 自选(0) -> RWA 合约(2)：TabBarView 内部会先 jump 到中间页，不能被当成用户翻页。
    probe.controller.animateTo(2);
    final seenIndexes = <int>{};
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      seenIndexes.add(probe.controller.index);
    }

    expect(seenIndexes, {2}, reason: '切换过程中控制器索引不应经过中间 Tab');
    expect(probe.shown, isNot(contains(1)), reason: '程序切换不应触发中间页的懒创建');
    expect(probe.controller.index, 2);
  });

  testWidgets('反向非相邻切换同样不经过中间 Tab', (tester) async {
    final probe = await pumpHost(tester);
    probe.controller.index = 2;
    await tester.pumpAndSettle();
    probe.shown.clear();

    probe.controller.animateTo(0);
    final seenIndexes = <int>{};
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      seenIndexes.add(probe.controller.index);
    }

    expect(seenIndexes, {0});
    expect(probe.shown, isNot(contains(1)));
  });

  testWidgets('用户手势翻页结束后仍会通知目标页', (tester) async {
    final probe = await pumpHost(tester);

    await tester.fling(
        find.byType(ExtendedTabBarView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(probe.controller.index, 1);
    expect(probe.shown, contains(1));
  });
}

class _Probe {
  late TabController controller;
  final List<int> shown = [];
}

class _Host extends StatefulWidget {
  const _Host({required this.probe});

  final _Probe probe;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with TickerProviderStateMixin {
  late final TabController _controller = TabController(length: 3, vsync: this);

  @override
  void initState() {
    super.initState();
    widget.probe.controller = _controller;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MSXQuotaTextTabBar(
            controller: _controller, labels: const ['A', 'B', 'C']),
        Expanded(
          // 与行情页相同的翻页结束监听，由共用函数决定是否真的需要创建目标页。
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) => handleMSXQuotaPageScrollEnd(
              notification,
              _controller,
              (index) {
                widget.probe.shown.add(index);
                if (_controller.index != index) {
                  _controller.animateTo(index);
                }
              },
            ),
            child: ExtendedTabBarView(
              controller: _controller,
              children: const [SizedBox(), SizedBox(), SizedBox()],
            ),
          ),
        ),
      ],
    );
  }
}
