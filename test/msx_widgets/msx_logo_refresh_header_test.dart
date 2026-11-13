import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_logo_loading_frames.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  Widget buildApp(RefreshController controller, Brightness brightness) {
    return MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: RefreshConfiguration(
        headerBuilder: () => const MSXLogoRefreshHeader(),
        headerTriggerDistance: 80,
        child: SmartRefresher(
          controller: controller,
          onRefresh: () {},
          child: ListView(children: const [SizedBox(height: 800)]),
        ),
      ),
    );
  }

  /// 手势下拉超过触发距离并松手，使头部进入刷新状态。
  Future<void> pullDown(WidgetTester tester) async {
    await tester.drag(find.byType(Scrollable), const Offset(0, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  MSXLogoRefreshPainter findPainter(WidgetTester tester) {
    final paint = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .firstWhere((w) => w.painter is MSXLogoRefreshPainter);
    return paint.painter! as MSXLogoRefreshPainter;
  }

  testWidgets('下拉阶段：描边进度随手指距离联动，上推回退，停手保持，达到触发距离才画满', (tester) async {
    final controller = RefreshController();
    await tester.pumpWidget(buildApp(controller, Brightness.light));
    final gesture =
        await tester.startGesture(tester.getCenter(find.byType(Scrollable)));
    // 先越过拖动阈值，再测量各位置
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    final painter = findPainter(tester);
    expect(painter.loading.value, isFalse);
    final p1 = painter.progress.value;
    expect(p1, greaterThan(0));
    expect(p1, lessThan(1), reason: '未到触发距离不应画满');

    // 继续下拉：进度增加
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    final p2 = painter.progress.value;
    expect(p2, greaterThan(p1));

    // 手指停住：时间流逝进度不变
    await tester.pump(const Duration(seconds: 1));
    expect(painter.progress.value, p2);

    // 上推：进度回退
    await gesture.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(painter.progress.value, lessThan(p2));

    // 下拉到触发距离以上：刚好画满
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    expect(painter.progress.value, 1);
    expect(painter.loading.value, isFalse);
    await gesture.up();
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('未达触发距离松手：填充随回弹逐步消失，不进入 Loading', (tester) async {
    final controller = RefreshController();
    await tester.pumpWidget(buildApp(controller, Brightness.light));
    final gesture =
        await tester.startGesture(tester.getCenter(find.byType(Scrollable)));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    final painter = findPainter(tester);
    final held = painter.progress.value;
    expect(held, inExclusiveRange(0, 1));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 150));
    final mid = painter.progress.value;
    expect(mid, lessThan(held), reason: '松手后应逐步减少而非瞬间消失或保持');
    await tester.pump(const Duration(seconds: 3));
    expect(painter.progress.value, 0);
    expect(painter.loading.value, isFalse);
  });

  testWidgets('松手后进入 Loading 并循环播放，结束后回到初始状态', (tester) async {
    final controller = RefreshController();
    await tester.pumpWidget(buildApp(controller, Brightness.light));
    await pullDown(tester);

    final painter = findPainter(tester);
    expect(painter.loading.value, isTrue, reason: '松手后应切换到 Loading 帧动画');
    final first = painter.loop.value;
    await tester.pump(const Duration(milliseconds: 400));
    expect(painter.loop.value, isNot(first), reason: '刷新中循环进度应随时间变化');
    expect((painter.loop as AnimationController).duration,
        const Duration(milliseconds: 1900));

    controller.refreshCompleted();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(painter.loading.value, isFalse);
    expect(painter.progress.value, 0);
  });

  test('Loading 帧数据：各表长度一致，数值在 0~1 且起点不大于终点', () {
    const frames = MSXLogoLoadingFrames.loading;
    expect(frames.starts.length, frames.ends.length);
    for (var s = 0; s < frames.starts.length; s++) {
      expect(frames.starts[s].length, frames.count);
      expect(frames.ends[s].length, frames.count);
      for (var i = 0; i < frames.count; i++) {
        expect(frames.starts[s][i], inInclusiveRange(0, 1));
        expect(frames.ends[s][i], inInclusiveRange(0, 1));
        expect(frames.starts[s][i] <= frames.ends[s][i], isTrue);
      }
    }
  });

  test('Loading 帧数据与 SVG 关键帧一致：3 段接力、1.9s，首尾帧衔接', () {
    const frames = MSXLogoLoadingFrames.loading;
    expect(frames.duration, const Duration(milliseconds: 1900));
    expect(frames.count, 301);
    expect(frames.starts.length, 3);
    // 第 0 帧：只有第一段可见（0.2449~0.2566）
    expect(frames.starts[0].first, 0.2449);
    expect(frames.ends[0].first, closeTo(0.2566, 0.0001));
    expect(frames.ends[1].first, 0);
    expect(frames.ends[2].first, 0);
    // 最后一帧：只有第三段可见，且与第 0 帧第一段位置相同，循环无跳变
    expect(frames.ends[0].last, 0);
    expect(frames.ends[1].last, 0);
    expect(frames.starts[2].last, frames.starts[0].first);
    expect(frames.ends[2].last, closeTo(frames.ends[0].first, 0.0001));
  });

  // 亮暗色分别使用设计稿对应的轨道色与描边色
  const expectedColors = {
    Brightness.light: [Color(0xFFEBEDF1), Color(0xFF0D0E0F)],
    Brightness.dark: [Color(0xFF2B2E33), Color(0xFFF2F4F6)],
  };
  for (final entry in expectedColors.entries) {
    testWidgets('${entry.key.name} 模式使用设计稿对应的轨道色与描边色', (tester) async {
      final controller = RefreshController();
      await tester.pumpWidget(buildApp(controller, entry.key));
      await pullDown(tester);

      final painter = findPainter(tester);
      expect(painter.trackColor, entry.value[0]);
      expect(painter.strokeColor, entry.value[1]);
    });
  }
}
