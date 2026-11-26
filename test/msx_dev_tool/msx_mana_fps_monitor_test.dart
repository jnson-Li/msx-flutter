import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_test/flutter_test.dart';

List<FrameTiming> _frames(int count, {required int end, required int step}) {
  return List.generate(count, (index) {
    final finish = end - (count - index - 1) * step;
    return FrameTiming(
      vsyncStart: finish - 4000,
      buildStart: finish - 3000,
      buildFinish: finish - 2000,
      rasterStart: finish - 1000,
      rasterFinish: finish,
      rasterFinishWallTime: finish,
    );
  });
}

void main() {
  testWidgets('显示已完成帧的 FPS，保留耗时图，静止后归零', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const MaterialApp(home: ManaFpsMonitor()));
    expect(find.text('FPS: 0'), findsOneWidget);
    expect(find.byType(PerformanceOverlay), findsOneWidget);

    final report = tester.binding.platformDispatcher.onReportTimings!;
    final frames = _frames(60, end: 3000000, step: 16667);
    report(frames.sublist(0, 17));
    report(frames.sublist(17));
    await tester.pump(const Duration(seconds: 1));
    final fps = find.text('FPS: 60');
    expect(fps, findsOneWidget);
    expect(
        tester.getBottomLeft(fps).dy,
        lessThanOrEqualTo(
            tester.getTopLeft(find.byType(PerformanceOverlay)).dy));

    // 两个批次的回调间距不代表实际帧间距。
    report(_frames(30, end: 4000000, step: 33333));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('FPS: 30'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('FPS: 0'), findsOneWidget);

    // 读数更新产生的孤立帧不会让空闲读数自行振荡。
    report(_frames(1, end: 6000000, step: 16667));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('FPS: 0'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    tester.binding.platformDispatcher.onReportTimings
        ?.call(_frames(60, end: 8000000, step: 16667));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('两个读数共用采样，后台停止，最后一个关闭后释放',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    Widget readout(String name) => ValueListenableBuilder<int>(
          key: ValueKey(name),
          valueListenable: manaRenderedFps,
          builder: (context, fps, child) => Text('$name $fps'),
        );
    Widget app({bool first = true, bool second = true}) => MaterialApp(
          home: Column(
            children: [
              if (first) readout('ball'),
              if (second) readout('panel'),
            ],
          ),
        );

    await tester.pumpWidget(app());
    final report = tester.binding.platformDispatcher.onReportTimings!;
    report(_frames(60, end: 3000000, step: 16667));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ball 60'), findsOneWidget);
    expect(find.text('panel 60'), findsOneWidget);

    await tester.pumpWidget(app(second: false));
    report(_frames(30, end: 4000000, step: 33333));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ball 30'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    report(_frames(120, end: 5000000, step: 8333));
    await tester.pump(const Duration(seconds: 1));
    expect(manaRenderedFps.value, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    report(_frames(60, end: 7000000, step: 16667));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ball 60'), findsOneWidget);

    await tester.pumpWidget(app(first: false, second: false));
    report(_frames(60, end: 9000000, step: 16667));
    await tester.pump(const Duration(seconds: 1));
    expect(manaRenderedFps.value, 0);
  });
}
