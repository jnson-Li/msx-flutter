import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_env_config.dart';

import 'msx_page_performance.dart';
import 'msx_web_performance_path.dart';

class MSXWebLoadSample {
  const MSXWebLoadSample({
    required this.path,
    required this.webGame,
    required this.environment,
    required this.elapsedMs,
    required this.outcome,
    required this.finishedAt,
  });

  final String path;
  final bool webGame;
  final MSXEnv environment;
  final int elapsedMs;
  final MSXLoadOutcome outcome;
  final DateTime finishedAt;

  String get groupKey => '${environment.name}:$webGame:$path';
}

/// 仅供调试看板使用。调用方只传现有计时器生成的脱敏路径。
class MSXWebLoadHistory extends ChangeNotifier {
  static final instance = MSXWebLoadHistory();
  static const capacity = 100;

  final _samples = Queue<MSXWebLoadSample>();

  Iterable<MSXWebLoadSample> get newestFirst => _samples.toList().reversed;

  void record({
    required String page,
    required bool webGame,
    required MSXEnv environment,
    required int elapsedMs,
    required MSXLoadOutcome outcome,
  }) {
    if (_samples.length == capacity) _samples.removeFirst();
    _samples.addLast(MSXWebLoadSample(
      path: msxWebPerformancePathWithoutLocale(page),
      webGame: webGame,
      environment: environment,
      elapsedMs: elapsedMs,
      outcome: outcome,
      finishedAt: DateTime.now(),
    ));
    notifyListeners();
  }

  void clear() {
    if (_samples.isEmpty) return;
    _samples.clear();
    notifyListeners();
  }
}
