import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_tab_slide_switcher.dart';

/// 首页一级 Tab：点击后内容滑动必须和 Tab 高亮同时开始，而不是等切换动画结束。
void main() {
  testWidgets('点击 Tab 的瞬间内容就开始滑动，不等切换动画结束', (tester) async {
    const host = _Host(trackOnlyAfterSettle: true);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: host)));
    final state = tester.state<_HostState>(find.byType(_Host));

    state.controller.animateTo(1, duration: const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    // 此时 Tab 控制器还在切换动画中，内容已经应该有两页在滑动。
    expect(state.controller.indexIsChanging, isTrue);
    expect(find.byKey(const ValueKey('page-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('page-1')), findsOneWidget);
    final left = tester.getTopLeft(find.byKey(const ValueKey('page-1'))).dx;
    expect(left, greaterThan(0));
    expect(left, lessThan(400), reason: '新页应已经从右边滑入了一部分');

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-0')), findsNothing);
    expect(tester.getTopLeft(find.byKey(const ValueKey('page-1'))).dx, 0);
  });

  testWidgets('保存索引和埋点仍只在切换动画结束后触发一次', (tester) async {
    const host = _Host(trackOnlyAfterSettle: true);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: host)));
    final state = tester.state<_HostState>(find.byType(_Host));

    state.controller.animateTo(1, duration: const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.saved, isEmpty, reason: '动画中不应保存和埋点');

    await tester.pumpAndSettle();
    expect(state.saved, [1], reason: '动画结束后只保存、埋点一次');
  });

  testWidgets('跨多个 Tab 点击时内容同样立刻开始滑动', (tester) async {
    const host = _Host(trackOnlyAfterSettle: true);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: host)));
    final state = tester.state<_HostState>(find.byType(_Host));

    state.controller.animateTo(3, duration: const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.byKey(const ValueKey('page-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('page-0')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(state.saved, [3]);
  });
}

/// 复刻首页一级榜单的监听写法：动画中只刷新内容，动画结束后才保存和埋点。
class _Host extends StatefulWidget {
  const _Host({required this.trackOnlyAfterSettle});

  final bool trackOnlyAfterSettle;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final TabController controller = TabController(length: 5, vsync: this);
  final List<int> saved = [];
  int _shownIndex = 0;

  @override
  void initState() {
    super.initState();
    controller.addListener(_onTab);
  }

  /// 与 msx_market_ranking_list_view.dart 中的监听保持同一套规则。
  void _onTab() {
    if (!mounted) {
      return;
    }
    if (_shownIndex != controller.index) {
      setState(() => _shownIndex = controller.index);
    }
    if (controller.indexIsChanging) {
      return;
    }
    saved.add(controller.index);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 400,
        child: MSXTabSlideSwitcher(
          index: _shownIndex,
          child: SizedBox(
            key: ValueKey('page-$_shownIndex'),
            width: 400,
            height: 100,
          ),
        ),
      ),
    );
  }
}
