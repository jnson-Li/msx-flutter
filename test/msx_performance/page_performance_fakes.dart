import 'dart:async';

import 'package:msx/msx_performance/msx_page_performance.dart';

class FakeLoadTrace implements MSXLoadTrace {
  FakeLoadTrace(this.name);
  final String name;
  final attributes = <String, String>{};
  final metrics = <String, int>{};
  final events = <String>[];
  Completer<void>? startGate;
  bool failStart = false;
  bool failAttributes = false;
  bool failStop = false;
  @override
  Future<void> start() async {
    events.add('start');
    await startGate?.future;
    if (failStart) throw StateError('fixture');
    events.add('started');
  }

  @override
  void attribute(String name, String value) {
    if (failAttributes) throw StateError('fixture');
    attributes[name] = value;
  }

  @override
  void metric(String name, int value) => metrics[name] = value;
  @override
  Future<void> stop() async {
    events.add('stop');
    if (failStop) throw StateError('fixture');
  }
}

class FakePagePerformance {
  FakePagePerformance({
    Duration timeout = const Duration(seconds: 60),
    Stopwatch Function()? stopwatchFactory,
  }) {
    performance = MSXPagePerformance(
      enabled: () => enabled,
      timeout: timeout,
      stopwatchFactory: stopwatchFactory,
      traceFactory: (name) {
        final trace = FakeLoadTrace(name);
        traces.add(trace);
        return trace;
      },
    );
  }
  bool enabled = true;
  late final MSXPagePerformance performance;
  final traces = <FakeLoadTrace>[];
}

Future<void> flushPerformance() => Future<void>.delayed(Duration.zero);
