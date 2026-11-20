import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_tab_slide_switcher.dart';

void main() {
  Widget host(int index, {TextDirection dir = TextDirection.ltr}) {
    return MaterialApp(
      home: Directionality(
        textDirection: dir,
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              child: MSXTabSlideSwitcher(
                index: index,
                child: _Page(index),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double left(WidgetTester tester, int page) =>
      tester.getTopLeft(find.byKey(ValueKey('page-$page'))).dx;

  testWidgets('平时只显示当前页，不带旧页', (tester) async {
    await tester.pumpWidget(host(0));

    expect(find.byKey(const ValueKey('page-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('page-1')), findsNothing);
    expect(left(tester, 0), 0);
  });

  testWidgets('索引变大：新页从右边滑入，旧页向左滑出', (tester) async {
    await tester.pumpWidget(host(0));
    await tester.pumpWidget(host(1));
    await tester.pump(const Duration(milliseconds: 100));

    // 动画中途：两页同时在，新页在右、旧页在左，整体向左移动。
    expect(find.byKey(const ValueKey('page-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('page-1')), findsOneWidget);
    expect(left(tester, 1), greaterThan(0));
    expect(left(tester, 1), lessThan(400));
    expect(left(tester, 0), lessThan(0));
    expect(left(tester, 0), greaterThan(-400));

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-0')), findsNothing);
    expect(left(tester, 1), 0);
  });

  testWidgets('索引变小：方向相反，新页从左边滑入', (tester) async {
    await tester.pumpWidget(host(2));
    await tester.pumpWidget(host(1));
    await tester.pump(const Duration(milliseconds: 100));

    expect(left(tester, 1), lessThan(0));
    expect(left(tester, 2), greaterThan(0));

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page-2')), findsNothing);
    expect(left(tester, 1), 0);
  });

  testWidgets('从右到左书写方向下左右镜像', (tester) async {
    await tester.pumpWidget(host(0, dir: TextDirection.rtl));
    await tester.pumpWidget(host(1, dir: TextDirection.rtl));
    await tester.pump(const Duration(milliseconds: 100));

    expect(left(tester, 1), lessThan(0));
  });

  testWidgets('有 contentPadding 时：内容缩进，但滑动裁剪框仍铺满整行宽度', (tester) async {
    // 模拟首页：屏幕宽 400，页面左右各 16 的内边距放在每页内部。
    Widget build(int index) => MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 400,
                child: MSXTabSlideSwitcher(
                  index: index,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _Page(index, width: double.infinity),
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(build(0));

    // 静止时内容比整行窄 32，左右各缩进 16。
    expect(left(tester, 0), 16);
    expect(
      tester.getSize(find.byKey(const ValueKey('page-0'))).width,
      400 - 32,
    );
    // 裁剪框铺满 400，没有被内边距收窄。
    final clip = tester.getRect(find.byType(ClipRect));
    expect(clip.left, 0);
    expect(clip.width, 400);

    await tester.pumpWidget(build(1));
    await tester.pump(const Duration(milliseconds: 100));

    // 滑动中新页的左边缘可以进入屏幕最左侧 16 以内，而不是在 16 处被截断。
    // 旧页向左滑出时，左边缘应该小于 16（一路滑到屏幕边缘之外）。
    expect(left(tester, 0), lessThan(16));
    // 新页从右边进来，右边缘（含内边距）不会超出通栏范围之外被提前截断。
    final newRight =
        tester.getTopRight(find.byKey(const ValueKey('page-1'))).dx;
    expect(newRight, greaterThan(400 - 16));
  });

  testWidgets('滑动中旧页不响应点击，新页正常响应', (tester) async {
    var oldTaps = 0;
    var newTaps = 0;
    Widget build(int index) => MaterialApp(
          home: Scaffold(
            body: MSXTabSlideSwitcher(
              index: index,
              child: GestureDetector(
                key: ValueKey('tap-$index'),
                behavior: HitTestBehavior.opaque,
                onTap: () => index == 0 ? oldTaps++ : newTaps++,
                child: const SizedBox(width: 800, height: 100),
              ),
            ),
          ),
        );
    await tester.pumpWidget(build(0));
    await tester.pumpWidget(build(1));
    await tester.pump(const Duration(milliseconds: 100));

    // 中途旧页在左、新页在右，两页横向各自覆盖不同区域。
    final oldRect = tester.getRect(find.byKey(const ValueKey('tap-0')));
    final newRect = tester.getRect(find.byKey(const ValueKey('tap-1')));
    expect(oldRect.left, lessThan(newRect.left));

    // 旧页最左侧只被旧页覆盖：点击被忽略。
    await tester.tapAt(Offset(oldRect.left.clamp(0, 790) + 5, 50));
    expect(oldTaps, 0);
    // 新页最右侧只被新页覆盖：正常响应。
    await tester.tapAt(const Offset(795, 50));
    expect(newTaps, 1);
  });

  testWidgets('切换前后同一页的 State 不会因动画开始或结束而重建', (tester) async {
    _Page.created = 0;
    await tester.pumpWidget(host(0));
    expect(_Page.created, 1);

    await tester.pumpWidget(host(1));
    expect(_Page.created, 2, reason: '新页只创建一次');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(_Page.created, 2, reason: '动画期间和结束时都不应重新创建新页');
  });

  testWidgets('连续切换：中途再切不会残留多余的旧页', (tester) async {
    await tester.pumpWidget(host(0));
    await tester.pumpWidget(host(1));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(host(2));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('page-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('page-0')), findsNothing);
    expect(find.byKey(const ValueKey('page-1')), findsNothing);
    expect(left(tester, 2), 0);
  });
}

class _Page extends StatefulWidget {
  const _Page(this.index, {this.width = 400});

  static int created = 0;

  final int index;
  final double width;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    _Page.created++;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: ValueKey('page-${widget.index}'),
      width: widget.width,
      height: 100,
    );
  }
}
