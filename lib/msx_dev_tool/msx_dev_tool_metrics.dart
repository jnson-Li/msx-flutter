import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mana/flutter_mana.dart';

/// Shows rendered FPS, process CPU and resident memory on the debug overlay.
class MSXDevToolMetrics extends StatefulWidget {
  const MSXDevToolMetrics({super.key, this.readResidentBytes});

  @visibleForTesting
  final int Function()? readResidentBytes;

  @override
  State<MSXDevToolMetrics> createState() => _MSXDevToolMetricsState();
}

class _MSXDevToolMetricsState extends State<MSXDevToolMetrics>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('msx/dev_tool_metrics');
  static const _interval = Duration(seconds: 1);
  static const _rimWidth = 2.0;

  Timer? _timer;
  int _generation = 0;
  bool _sampling = false;
  _CpuCounters? _previous;
  int? _cpuPercent;
  int? _memoryMiB;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    if (binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed) {
      _start();
    }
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
    if (_timer != null) return;
    _timer = Timer.periodic(_interval, (_) => unawaited(_sample()));
    unawaited(_sample());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _generation++;
    _previous = null;
  }

  @override
  void dispose() {
    _stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _sample() async {
    if (_sampling) return;
    _sampling = true;
    final generation = _generation;
    try {
      final counters = await _readCpu();
      if (!mounted || _generation != generation) return;
      final previous = _previous;
      final cpu = previous == null ? null : counters?.usageSince(previous);
      _previous = counters;
      final bytes = widget.readResidentBytes?.call() ?? ProcessInfo.currentRss;
      final memory = bytes > 0 ? (bytes / (1024 * 1024)).round() : null;
      if (_cpuPercent != cpu || _memoryMiB != memory) {
        setState(() {
          _cpuPercent = cpu;
          _memoryMiB = memory;
        });
      }
    } finally {
      _sampling = false;
    }
  }

  Future<_CpuCounters?> _readCpu() async {
    try {
      final values = await _channel.invokeMapMethod<String, int>('sampleCpu');
      final cpu = values?['cpuMicros'];
      final wall = values?['wallMicros'];
      final cores = values?['cores'];
      if (cpu == null || wall == null || cores == null || cores < 1) {
        return null;
      }
      return _CpuCounters(cpu, wall, cores);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cpu = _cpuPercent == null ? '—' : '$_cpuPercent%';
    final memory = _memoryMiB == null ? '—' : '$_memoryMiB MiB';
    final load = _LoadLevel.fromCpu(_cpuPercent);
    final cpuPercent = _cpuPercent ?? 0;
    final cpuFill = cpuPercent == 0 ? 0.0 : cpuPercent.clamp(10, 100) / 100;
    return RepaintBoundary(
      child: ValueListenableBuilder<int>(
        valueListenable: manaRenderedFps,
        builder: (context, fps, _) => Semantics(
          excludeSemantics: true,
          label: '调试工具，Flutter $fps FPS，CPU $cpu，内存 $memory，${load.label}',
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: load.rimColor, width: _rimWidth),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x261A2533),
                  blurRadius: 7,
                  offset: Offset(1, 4),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cpuFill > 0)
                  Positioned.fill(
                    left: _rimWidth,
                    top: _rimWidth,
                    right: _rimWidth,
                    bottom: _rimWidth,
                    child: ClipOval(
                      child: FractionallySizedBox(
                        alignment: Alignment.bottomCenter,
                        heightFactor: cpuFill,
                        child: ColoredBox(color: load.fillColor),
                      ),
                    ),
                  ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: '$fps',
                              style: TextStyle(color: _fpsColor(fps)),
                              children: const [
                                TextSpan(
                                  text: ' FPS',
                                  style: TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 7,
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text('CPU $cpu', style: _secondaryStyle),
                          Text(memory, style: _secondaryStyle),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _fpsColor(int fps) {
    // The debug readout uses a 60 FPS target, independent of display refresh.
    if (fps <= 0) return const Color(0xFF475569);
    if (fps >= 54) return const Color(0xFF166534);
    if (fps >= 45) return const Color(0xFF92400E);
    return const Color(0xFFB91C1C);
  }

  static const _secondaryStyle = TextStyle(
    color: Color(0xFF334155),
    fontSize: 8,
    height: 1.2,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

enum _LoadLevel {
  unknown(Color(0xB3808790), Colors.transparent, '等待采样'),
  normal(Color(0xB300DD00), Color(0xFFE2F5E9), '负载正常'),
  elevated(Color(0xB3E8A600), Color(0xFFFFF2D4), '负载偏高'),
  high(Color(0xB3FF0000), Color(0xFFFFE8E8), '高负载');

  const _LoadLevel(this.rimColor, this.fillColor, this.label);

  final Color rimColor;
  final Color fillColor;
  final String label;

  static _LoadLevel fromCpu(int? cpuPercent) {
    if (cpuPercent == null) return unknown;
    if (cpuPercent >= 80) return high;
    if (cpuPercent >= 60) return elevated;
    return normal;
  }
}

class _CpuCounters {
  const _CpuCounters(this.cpuMicros, this.wallMicros, this.cores);

  final int cpuMicros;
  final int wallMicros;
  final int cores;

  int? usageSince(_CpuCounters previous) {
    final elapsed = wallMicros - previous.wallMicros;
    final used = cpuMicros - previous.cpuMicros;
    if (elapsed <= 0 || used < 0) return null;
    return (100 * used / (elapsed * cores)).round().clamp(0, 100);
  }
}
