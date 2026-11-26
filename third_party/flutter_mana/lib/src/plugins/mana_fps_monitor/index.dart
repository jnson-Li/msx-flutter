import 'dart:async';
import 'dart:collection';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_mana/flutter_mana.dart';

import 'icon.dart';

class ManaFpsMonitor extends StatefulWidget implements ManaPluggable {
  const ManaFpsMonitor({super.key});

  @override
  State<ManaFpsMonitor> createState() => _ManaFpsMonitorState();

  @override
  Widget? buildWidget(BuildContext? context) => this;

  @override
  String getLocalizedDisplayName(Locale locale) {
    switch (locale.languageCode) {
      case 'zh':
        return '帧率监控';
      default:
        return 'Fps Monitor';
    }
  }

  @override
  ImageProvider<Object> get iconImageProvider => iconImage;

  @override
  String get name => 'mana_fps_monitor';

  @override
  void onTrigger() {}
}

class _ManaFpsMonitorState extends State<ManaFpsMonitor> {
  @override
  Widget build(BuildContext context) {
    return ManaFloatingWindow(
      name: widget.name,
      initialHeight: 200,
      initialWidth: double.infinity,
      showModal: false,
      header: const _FpsReadout(),
      body: SizedBox(
        width: MediaQuery.of(context).size.width,
        child: PerformanceOverlay.allEnabled(),
      ),
    );
  }
}

class _FpsReadout extends StatefulWidget {
  const _FpsReadout();

  @override
  State<_FpsReadout> createState() => _FpsReadoutState();
}

class _FpsReadoutState extends State<_FpsReadout> {
  final Queue<int> _frameEnds = Queue<int>();
  Timer? _updateTimer;
  Timer? _idleTimer;
  int _fps = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_recordFrames);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_recordFrames);
    _updateTimer?.cancel();
    _idleTimer?.cancel();
    super.dispose();
  }

  void _recordFrames(List<FrameTiming> timings) {
    if (timings.isEmpty) return;
    for (final timing in timings) {
      _frameEnds.addLast(timing.timestampInMicroseconds(FramePhase.rasterFinish));
    }
    // Flutter batches timing reports. Count raster completions in the trailing
    // second of engine timestamps so report cadence doesn't change the FPS.
    final cutoff = _frameEnds.last - Duration.microsecondsPerSecond;
    while (_frameEnds.first <= cutoff) {
      _frameEnds.removeFirst();
    }
    _updateTimer ??= Timer(const Duration(milliseconds: 500), () {
      _updateTimer = null;
      // A lone frame may come from updating the monitor itself while idle.
      _showFps(_frameEnds.length < 2 ? 0 : _frameEnds.length);
    });
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(milliseconds: 1500), () {
      _frameEnds.clear();
      _showFps(0);
    });
  }

  void _showFps(int fps) {
    if (_fps == fps) return;
    setState(() => _fps = fps);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 4),
        child: Text('FPS: $_fps',
            style: const TextStyle(color: Colors.black87, fontSize: 13)),
      );
}
