import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_order_submission.dart';

void main() {
  late MSXSpotOrderSubmission submission;
  late List<String> events;
  var disposed = false;

  setUp(() {
    events = [];
    disposed = false;
    submission = MSXSpotOrderSubmission(
      showLoading: () => events.add('show'),
      dismissLoading: () => events.add('dismiss'),
    );
  });

  tearDown(() {
    if (!disposed) submission.dispose();
  });

  testWidgets('loading stays beyond 500ms until the order succeeds',
      (tester) async {
    final response = Completer<String>();
    final result = submission.run(() {
      events.add('request');
      return response.future;
    }).then((value) {
      events.add('success');
      expect(submission.value, false);
      return value;
    });
    expect(submission.value, true);
    expect(events, ['show', 'request']);
    await tester.pump(const Duration(seconds: 2));
    expect(submission.value, true);
    expect(events, ['show', 'request']);
    response.complete('order-id');
    expect(await result, 'order-id');
    expect(events, ['show', 'request', 'dismiss', 'success']);
  });

  test('failed and timed-out requests release loading before error handling',
      () async {
    for (final error in [
      StateError('business failure'),
      TimeoutException('timeout')
    ]) {
      final response = Completer<String>();
      final result = submission.run(() => response.future);
      final assertion = expectLater(result, throwsA(same(error)));
      expect(submission.value, true);
      response.completeError(error);
      await assertion;
      expect(submission.value, false);
    }
    expect(events, ['show', 'dismiss', 'show', 'dismiss']);
  });

  test('synchronous request failure also releases loading', () async {
    const error = FormatException('invalid parameters');
    await expectLater(
        submission.run<String>(() => throw error), throwsA(same(error)));
    expect(submission.value, false);
    expect(events, ['show', 'dismiss']);
  });

  test('failure feedback errors release the lock and preserve the next submission',
      () async {
    final requestError = StateError('request failure');
    Object? seenError;
    var lockedDuringFeedback = false;
    final result = await submission.run<String>(
      () async => throw requestError,
      onFailure: (error) async {
        seenError = error;
        lockedDuringFeedback = submission.value;
        throw StateError('feedback failure');
      },
    );
    expect(result, isNull);
    expect(seenError, same(requestError));
    expect(lockedDuringFeedback, isTrue);
    expect(submission.value, isFalse);
    expect(await submission.run(() async => 'next order'), 'next order');
    expect(events, ['show', 'dismiss', 'show', 'dismiss']);
  });

  test('empty response releases loading without inventing success', () async {
    expect(await submission.run<Object?>(() async => null), isNull);
    expect(submission.value, false);
    expect(events, ['show', 'dismiss']);
  });

  test('in-flight duplicate is ignored and a later submission can start',
      () async {
    final response = Completer<String>();
    var calls = 0;
    final first = submission.run(() {
      calls++;
      return response.future;
    });
    expect(
        await submission.run(() async {
          calls++;
          return 'duplicate';
        }),
        isNull);
    expect(calls, 1);
    expect(submission.value, true);
    expect(events, ['show']);
    response.complete('first');
    expect(await first, 'first');
    expect(
        await submission.run(() async {
          calls++;
          return 'second';
        }),
        'second');
    expect(calls, 2);
    expect(events, ['show', 'dismiss', 'show', 'dismiss']);
  });

  test('page disposal dismisses once and ignores late request completion',
      () async {
    final response = Completer<String>();
    final result = submission.run(() => response.future);
    final states = <bool>[];
    submission.addListener(() => states.add(submission.value));
    submission.dispose();
    disposed = true;
    response.complete('old-page-order');
    expect(await result, 'old-page-order');
    expect(events, ['show', 'dismiss']);
    expect(states, isEmpty);
    var called = false;
    expect(
        await submission.run(() async {
          called = true;
          return 'ignored';
        }),
        isNull);
    expect(called, false);
  });
}
