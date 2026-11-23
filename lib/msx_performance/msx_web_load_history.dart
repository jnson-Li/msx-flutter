import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_env_config.dart';

import 'msx_page_performance.dart';
import 'msx_web_performance_path.dart';

class MSXWebLoadSample {
  MSXWebLoadSample({
    required this.path,
    required this.webGame,
    required this.environment,
    required this.elapsedMs,
    required this.outcome,
    required this.finishedAt,
    int? domReadyMs,
  }) : _domReadyMs = domReadyMs;

  final String path;
  final bool webGame;
  final MSXEnv environment;
  final int elapsedMs;
  int? _domReadyMs;
  int? get domReadyMs => _domReadyMs;
  final MSXLoadOutcome outcome;
  final DateTime finishedAt;

  int? get pageFinishedMs =>
      outcome == MSXLoadOutcome.success ? elapsedMs : null;

  String get groupKey => '${environment.name}:$webGame:$path';
}

/// 仅供调试看板使用。调用方只传现有计时器生成的脱敏路径。
class MSXWebLoadHistory extends ChangeNotifier {
  static final instance = MSXWebLoadHistory();
  static const capacity = 100;

  final _samples = Queue<MSXWebLoadSample>();

  Iterable<MSXWebLoadSample> get newestFirst => _samples.toList().reversed;

  MSXWebLoadSample record({
    required String page,
    required bool webGame,
    required MSXEnv environment,
    required int elapsedMs,
    required MSXLoadOutcome outcome,
    int? domReadyMs,
  }) {
    if (_samples.length == capacity) _samples.removeFirst();
    final sample = MSXWebLoadSample(
      path: msxWebPerformancePathWithoutLocale(page),
      webGame: webGame,
      environment: environment,
      elapsedMs: elapsedMs,
      domReadyMs: domReadyMs,
      outcome: outcome,
      finishedAt: DateTime.now(),
    );
    _samples.addLast(sample);
    notifyListeners();
    return sample;
  }

  void backfillDomReady(MSXWebLoadSample sample, int elapsedMs) {
    if (sample.webGame ||
        sample.outcome != MSXLoadOutcome.success ||
        sample.domReadyMs != null ||
        elapsedMs < 0 ||
        elapsedMs > sample.elapsedMs ||
        !_samples.contains(sample)) {
      return;
    }
    sample._domReadyMs = elapsedMs;
    notifyListeners();
  }

  void clear() {
    if (_samples.isEmpty) return;
    _samples.clear();
    notifyListeners();
  }
}
