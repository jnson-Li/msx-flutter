import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';

void main() {
  test(
      'same or different orders cannot submit concurrently during checks or HTTP',
      () async {
    // 所有委托共用一把锁，第二次操作不能复用公共校验结果再次提交。
    final guard = MSXFuturesFollowUpSubmissionGuard();
    final check = Completer<bool>();
    final response = Completer<void>();
    var checks = 0;
    final submitted = <int>[];
    Future<void> run(int order) => guard.run(
          canSubmit: () {
            checks++;
            return check.future;
          },
          submit: () {
            submitted.add(order);
            return response.future;
          },
        );
    final first = run(1);
    await run(1);
    await run(2);
    expect(checks, 1);
    expect(submitted, isEmpty);
    check.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(submitted, [1]);
    await run(2);
    expect(checks, 1);
    response.complete();
    await first;
    await run(2);
    expect(submitted, [1, 2]);
  });

  for (final outcome in [
    'denied',
    'unmounted',
    'check-error',
    'submit-error',
    'quantity-invalid'
  ]) {
    test('$outcome releases lock and permits retry', () async {
      final guard = MSXFuturesFollowUpSubmissionGuard();
      var submissions = 0;
      final attempt = guard.run(
        canSubmit: () async {
          if (outcome == 'check-error') throw StateError('check failed');
          return outcome != 'denied' && outcome != 'unmounted';
        },
        submit: () async {
          if (outcome == 'quantity-invalid') return;
          if (outcome == 'submit-error') throw StateError('submit failed');
          submissions++;
        },
      );
      if (outcome.endsWith('error')) {
        await expectLater(attempt, throwsStateError);
      } else {
        await attempt;
      }
      expect(submissions, 0);
      await guard.run(
          canSubmit: () async => true,
          submit: () async {
            submissions++;
          });
      expect(submissions, 1);
    });
  }
}
