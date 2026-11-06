import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';

Widget _app() {
  return MaterialApp(
    home: Scaffold(
      body: MSXQuotaHotRankScroll(
        headerSliverBuilder: (context, innerBoxIsScrolled) => const [
          SliverToBoxAdapter(child: SizedBox(height: 420, child: Text('总览'))),
        ],
        body: ListView.builder(
          itemExtent: 60,
          itemCount: 30,
          itemBuilder: (context, index) => Text('row-$index'),
        ),
      ),
    ),
  );
}

void main() {
  group('msxQuotaHotRankInnerHoldTarget', () {
    test('锁定期间超出锁定位置才拉回', () {
      expect(
        msxQuotaHotRankInnerHoldTarget(hold: true, pixels: 90, lockPixels: 0),
        0,
      );
    });

    test('未锁定、位置未超出、向回拖时不处理', () {
      expect(
        msxQuotaHotRankInnerHoldTarget(hold: false, pixels: 90, lockPixels: 0),
        isNull,
      );
      expect(
        msxQuotaHotRankInnerHoldTarget(hold: true, pixels: 0, lockPixels: 0),
        isNull,
      );
      expect(
        msxQuotaHotRankInnerHoldTarget(hold: true, pixels: -5, lockPixels: 0),
        isNull,
      );
    });
  });

  testWidgets('一次拖动穿过吸顶点后，列表保持在顶部；松手再拖才滚动列表', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 测试框架在 tearDown 之前检查全局调试变量，断言失败时也必须还原。
    try {
      await tester.pumpWidget(_app());
      await tester.pump();

      // 总览高 420：分多步拖 600，先收起总览，剩余 180 原本会带着列表一起滚走。
      final gesture = await tester.startGesture(const Offset(200, 400));
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(0, -50));
        await tester.pump(const Duration(milliseconds: 16));
      }
      // 停顿后再松手，避免惯性把列表带走，只验证拖动阶段。
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('row-0')).dy, 0);

      // 松手后重新拖动，列表可以正常滚动。
      await tester.drag(find.text('row-1'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('row-4')).dy, lessThan(240));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('总览未收起时向上甩，惯性停在吸顶位置；吸顶后再甩列表正常滚动', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    try {
      await tester.pumpWidget(_app());
      await tester.pump();

      // 快速上甩，速度足够把总览和列表都滚很远。
      await tester.fling(find.text('row-0'), const Offset(0, -300), 4000);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('row-0')).dy, 0);

      // 已吸顶后再甩，是新的手势，列表正常滚动。
      await tester.fling(find.text('row-3'), const Offset(0, -300), 4000);
      await tester.pumpAndSettle();
      expect(find.text('row-0'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
