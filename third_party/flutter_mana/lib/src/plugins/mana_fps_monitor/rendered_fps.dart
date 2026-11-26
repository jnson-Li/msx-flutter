import 'dart:async';
import 'dart:collection';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Flutter raster completions per second, shared by visible Mana readouts.
final ValueListenable<int> manaRenderedFps = _RenderedFps();

class _RenderedFps extends ValueNotifier<int> with WidgetsBindingObserver {
  _RenderedFps() : super(0);

  final _frameEnds = Queue<int>();
  Timer? _updateTimer;
  Timer? _idleTimer;
  bool _sampling = false;

  @override
  void addListener(VoidCallback listener) {
    final hadListeners = hasListeners;
    super.addListener(listener);
    if (hadListeners) return;
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    if (binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed) {
      _start();
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    final hadListeners = hasListeners;
    super.removeListener(listener);
    if (!hadListeners || hasListeners) return;
    WidgetsBinding.instance.removeObserver(this);
    _stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _stop();
    }
  }

  void _start() {
    if (_sampling) return;
    _sampling = true;
    SchedulerBinding.instance.addTimingsCallback(_recordFrames);
  }

  void _stop() {
    if (!_sampling) return;
    _sampling = false;
    SchedulerBinding.instance.removeTimingsCallback(_recordFrames);
    _updateTimer?.cancel();
    _updateTimer = null;
    _idleTimer?.cancel();
    _idleTimer = null;
    _frameEnds.clear();
    value = 0;
  }

  void _recordFrames(List<FrameTiming> timings) {
    if (timings.isEmpty) return;
    for (final timing in timings) {
      _frameEnds
          .addLast(timing.timestampInMicroseconds(FramePhase.rasterFinish));
    }
    // Engine timestamps keep the rolling count independent of reporting cadence.
    final cutoff = _frameEnds.last - Duration.microsecondsPerSecond;
    while (_frameEnds.first <= cutoff) {
      _frameEnds.removeFirst();
    }
    _updateTimer ??= Timer(const Duration(seconds: 1), () {
      _updateTimer = null;
      // Updating the debug overlay can itself produce one isolated frame.
      value = _frameEnds.length < 2 ? 0 : _frameEnds.length;
    });
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(milliseconds: 1500), () {
      _frameEnds.clear();
      value = 0;
    });
  }
}
