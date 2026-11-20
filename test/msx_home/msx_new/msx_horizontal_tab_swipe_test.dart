import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_horizontal_tab_swipe.dart';

void main() {
  late TabController controller;

  Future<void> pumpHost(WidgetTester tester, {int initialIndex = 0}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: _Host(
            initialIndex: initialIndex,
            onController: (c) => controller = c,
          ),
        ),
      ),
    );
  }

  testWidgets('向左滑切到下一个 Tab', (tester) async {
    await pumpHost(tester);

    await tester.drag(find.byKey(_Host.areaKey), const Offset(-120, 0));
    await tester.pumpAndSettle();

    expect(controller.index, 1);
  });

  testWidgets('向右滑回上一个 Tab', (tester) async {
    await pumpHost(tester, initialIndex: 2);

    await tester.drag(find.byKey(_Host.areaKey), const Offset(120, 0));
    await tester.pumpAndSettle();

    expect(controller.index, 1);
  });

  testWidgets('第一个 Tab 向右滑、最后一个 Tab 向左滑都不越界', (tester) async {
    await pumpHost(tester);
    await tester.drag(find.byKey(_Host.areaKey), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(controller.index, 0);

    controller.index = 4;
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(_Host.areaKey), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(controller.index, 4);
  });

  testWidgets('短距离快速轻扫也能切换', (tester) async {
    await pumpHost(tester);

    // 总位移 40 < 48，但 4 个采样点在 40ms 内完成，速度远大于阈值。
    // 事件必须带时间戳，否则速度估计器拿到的间隔恒为 0。
    final pointer = TestPointer(1);
    final start = tester.getCenter(find.byKey(_Host.areaKey));
    await tester.sendEventToBinding(pointer.down(start));
    var position = start;
    for (var i = 1; i <= 4; i++) {
      position += const Offset(-10, 0);
      await tester.sendEventToBinding(
        pointer.move(position, timeStamp: Duration(milliseconds: i * 10)),
      );
    }
    await tester.sendEventToBinding(
      pointer.up(timeStamp: const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(controller.index, 1);
  });

  testWidgets('短距离慢拖不切换', (tester) async {
    await pumpHost(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_Host.areaKey)),
    );
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(controller.index, 0);
  });

  testWidgets('竖向拖动不切换 Tab', (tester) async {
    await pumpHost(tester);

    await tester.drag(find.byKey(_Host.areaKey), const Offset(0, -150));
    await tester.pumpAndSettle();

    expect(controller.index, 0);
  });

  group('两级联动：先切二级 Tab，到头再切一级 Tab', () {
    late TabController inner;

    Future<void> pumpTwoLevel(
      WidgetTester tester, {
      int outerIndex = 1,
      int innerIndex = 0,
      int innerLength = 4,
      bool innerAttached = true,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: _TwoLevelHost(
              outerIndex: outerIndex,
              innerIndex: innerIndex,
              innerLength: innerLength,
              innerAttached: innerAttached,
              onControllers: (outer, innerController) {
                controller = outer;
                inner = innerController;
              },
            ),
          ),
        ),
      );
    }

    Future<void> swipeLeft(WidgetTester tester) async {
      await tester.drag(find.byKey(_Host.areaKey), const Offset(-120, 0));
      await tester.pumpAndSettle();
    }

    Future<void> swipeRight(WidgetTester tester) async {
      await tester.drag(find.byKey(_Host.areaKey), const Offset(120, 0));
      await tester.pumpAndSettle();
    }

    testWidgets('二级没到头时只切二级，一级不动', (tester) async {
      await pumpTwoLevel(tester, innerIndex: 1);

      await swipeLeft(tester);
      expect(inner.index, 2);
      expect(controller.index, 1);

      await swipeRight(tester);
      expect(inner.index, 1);
      expect(controller.index, 1);
    });

    testWidgets('二级滑到最后一个后继续左滑，切到下一个一级 Tab', (tester) async {
      await pumpTwoLevel(tester, innerIndex: 3);

      await swipeLeft(tester);

      expect(controller.index, 2);
      expect(inner.index, 3, reason: '二级已到头，不应被改动');
    });

    testWidgets('二级在第一个时继续右滑，切到上一个一级 Tab', (tester) async {
      await pumpTwoLevel(tester, innerIndex: 0);

      await swipeRight(tester);

      expect(controller.index, 0);
      expect(inner.index, 0);
    });

    testWidgets('连续左滑：二级逐个走完后才进入下一个一级 Tab', (tester) async {
      await pumpTwoLevel(tester, innerIndex: 0);

      final trace = <String>[];
      for (var i = 0; i < 5; i++) {
        await swipeLeft(tester);
        trace.add('${controller.index}:${inner.index}');
      }

      // 二级 0->1->2->3，然后才切一级 1->2；一级已切换后二级保持在原位。
      expect(trace, ['1:1', '1:2', '1:3', '2:3', '3:3']);
    });

    testWidgets('一级到头且二级到头时不再处理', (tester) async {
      await pumpTwoLevel(tester, outerIndex: 4, innerIndex: 3);

      await swipeLeft(tester);

      expect(controller.index, 4);
      expect(inner.index, 3);
    });

    testWidgets('没有登记二级（榜单未挂载）时直接切一级', (tester) async {
      await pumpTwoLevel(tester, innerAttached: false);

      await swipeLeft(tester);

      expect(controller.index, 2);
    });

    testWidgets('二级切换动画未结束时再次滑动不会穿透到一级', (tester) async {
      await pumpTwoLevel(tester, innerIndex: 0);

      await tester.drag(find.byKey(_Host.areaKey), const Offset(-120, 0));
      await tester.pump(const Duration(milliseconds: 20));
      expect(inner.indexIsChanging, isTrue);
      await tester.drag(find.byKey(_Host.areaKey), const Offset(-120, 0));
      await tester.pumpAndSettle();

      expect(inner.index, 1);
      expect(controller.index, 1);
    });
  });

  test('登记处只在登记的还是自己时才注销', () {
    final registry = MSXRankingSubTabRegistry();
    const a = TestVSync();
    final first = TabController(length: 2, vsync: a);
    final second = TabController(length: 2, vsync: a);
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    // 一级切换：新榜单先登记，旧榜单后销毁，不能把新登记抹掉。
    registry.attach(first);
    registry.attach(second);
    registry.detach(first);
    expect(registry.current, same(second));

    registry.detach(second);
    expect(registry.current, isNull);
  });
}

class _Host extends StatefulWidget {
  const _Host({required this.initialIndex, required this.onController});

  static const areaKey = Key('swipe-area');

  final int initialIndex;
  final void Function(TabController) onController;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(
    length: 5,
    vsync: this,
    initialIndex: widget.initialIndex,
  );

  @override
  void initState() {
    super.initState();
    widget.onController(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MSXHorizontalTabSwipe(
      controller: _controller,
      child: const SizedBox(
        key: _Host.areaKey,
        width: double.infinity,
        height: 300,
      ),
    );
  }
}

/// 模拟首页榜单：一级控制器在外层，二级控制器由内部榜单创建并向登记处登记。
class _TwoLevelHost extends StatefulWidget {
  const _TwoLevelHost({
    required this.outerIndex,
    required this.innerIndex,
    required this.innerLength,
    required this.innerAttached,
    required this.onControllers,
  });

  final int outerIndex;
  final int innerIndex;
  final int innerLength;
  final bool innerAttached;
  final void Function(TabController outer, TabController inner) onControllers;

  @override
  State<_TwoLevelHost> createState() => _TwoLevelHostState();
}

class _TwoLevelHostState extends State<_TwoLevelHost>
    with TickerProviderStateMixin {
  late final TabController _outer = TabController(
    length: 5,
    vsync: this,
    initialIndex: widget.outerIndex,
  );
  late final TabController _inner = TabController(
    length: widget.innerLength,
    vsync: this,
    initialIndex: widget.innerIndex,
  );
  final MSXRankingSubTabRegistry _registry = MSXRankingSubTabRegistry();

  @override
  void initState() {
    super.initState();
    if (widget.innerAttached) {
      _registry.attach(_inner);
    }
    widget.onControllers(_outer, _inner);
  }

  @override
  void dispose() {
    _registry.detach(_inner);
    _inner.dispose();
    _outer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MSXRankingSubTabScope(
      registry: _registry,
      child: MSXHorizontalTabSwipe(
        controller: _outer,
        innerController: () => _registry.current,
        child: const SizedBox(
          key: _Host.areaKey,
          width: double.infinity,
          height: 300,
        ),
      ),
    );
  }
}
