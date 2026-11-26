import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_route_resume_gate.dart';
import 'package:msx/msx_home/msx_model/msx_latest_work_coalescer.dart';

void main() {
  group('msxPageRouteCoverIsClear', () {
    test('没有覆盖动画或动画已收回时可以恢复页面', () {
      expect(msxPageRouteCoverIsClear(null), isTrue);
      expect(msxPageRouteCoverIsClear(kAlwaysDismissedAnimation), isTrue);
    });

    test('覆盖页还停在上面时不能恢复页面', () {
      expect(msxPageRouteCoverIsClear(kAlwaysCompleteAnimation), isFalse);
    });
  });

  group('MSXRouteResumeGate', () {
    testWidgets('转场已经结束时立刻执行', (tester) async {
      final gate = MSXRouteResumeGate();
      var count = 0;

      gate.runWhenSettled(null, () => count++);
      gate.runWhenSettled(kAlwaysDismissedAnimation, () => count++);

      expect(count, 2);
      expect(gate.isWaiting, isFalse);
    });

    testWidgets('返回动画进行中先不执行，动画结束后执行一次', (tester) async {
      final controller = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
      );
      addTearDown(controller.dispose);
      controller.value = 1;
      final gate = MSXRouteResumeGate();
      var count = 0;

      // 模拟 pop 已经把动画拨到反向，但还没收回。
      controller.reverse();
      gate.runWhenSettled(controller, () => count++);

      expect(count, 0);
      expect(gate.isWaiting, isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(count, 0);
      expect(controller.isAnimating, isTrue);

      await tester.pumpAndSettle();
      expect(count, 1);
      expect(gate.isWaiting, isFalse);
    });

    testWidgets('visible 先于反向动画到达时不丢刷新，动画收回后仍执行', (tester) async {
      final controller = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
      );
      addTearDown(controller.dispose);
      controller.value = 1;
      final gate = MSXRouteResumeGate();
      var count = 0;

      // 覆盖动画仍是 completed 时收到 visible，再多过一帧也还没开始反向。
      gate.runWhenSettled(controller, () => count++);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(count, 0);
      expect(gate.isWaiting, isTrue);

      controller.reverse();
      await tester.pumpAndSettle();

      expect(count, 1);
      expect(gate.isWaiting, isFalse);
    });

    testWidgets('返回手势取消后不再执行', (tester) async {
      final controller = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
      );
      addTearDown(controller.dispose);
      controller.value = 1;
      final gate = MSXRouteResumeGate();
      var count = 0;

      gate.runWhenSettled(controller, () => count++);
      controller.reverse();
      await tester.pump(const Duration(milliseconds: 80));
      controller.forward();
      await tester.pumpAndSettle();

      expect(count, 0);
      expect(gate.isWaiting, isFalse);
    });

    testWidgets('离开页面会取消还没执行的恢复', (tester) async {
      final controller = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
      );
      addTearDown(controller.dispose);
      controller.value = 1;
      final gate = MSXRouteResumeGate();
      var count = 0;

      gate.runWhenSettled(controller, () => count++);
      gate.cancel();
      controller.reverse();
      await tester.pumpAndSettle();

      expect(count, 0);
    });
  });

  group('MSXLatestWorkCoalescer', () {
    test('进行中的重复请求只在结束后补跑最新一次', () async {
      final coalescer = MSXLatestWorkCoalescer();
      final started = <int>[];
      final pending = <Completer<void>>[];

      void schedule(int value) {
        coalescer.schedule(() {
          started.add(value);
          final gate = Completer<void>();
          pending.add(gate);
          return gate.future;
        });
      }

      schedule(1);
      schedule(2);
      schedule(3);

      expect(started, <int>[1]);

      pending.single.complete();
      await Future<void>.delayed(Duration.zero);

      expect(started, <int>[1, 3]);
      pending.last.complete();
      await Future<void>.delayed(Duration.zero);
      expect(started, <int>[1, 3]);
    });

    test('取消后不再补跑排队中的任务', () async {
      final coalescer = MSXLatestWorkCoalescer();
      final started = <int>[];
      final first = Completer<void>();

      coalescer.schedule(() {
        started.add(1);
        return first.future;
      });
      coalescer.schedule(() async {
        started.add(2);
      });
      coalescer.cancel();
      first.complete();
      await Future<void>.delayed(Duration.zero);

      expect(started, <int>[1]);
    });

    test('同步抛错后仍会执行之后排进来的任务', () async {
      final coalescer = MSXLatestWorkCoalescer();
      final started = <int>[];
      final errors = <Object>[];

      await runZonedGuarded(() async {
        coalescer.schedule(() {
          throw StateError('failed');
        });
        coalescer.schedule(() async {
          started.add(2);
        });
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
      }, (error, stackTrace) {
        errors.add(error);
      });

      expect(errors.whereType<StateError>(), isNotEmpty);
      expect(started, <int>[2]);
    });
  });
}
