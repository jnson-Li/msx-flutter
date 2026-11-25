import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'msx_firebase_trace_context.dart';
import 'msx_web_performance_path.dart';

/// 隔离原生 Firebase；测试不初始化 SDK、不发送统计请求。
abstract class MSXLoadTrace {
  Future<void> start();
  void attribute(String name, String value);
  void metric(String name, int value);
  Future<void> stop();
}

class _FirebaseLoadTrace implements MSXLoadTrace {
  _FirebaseLoadTrace(String name)
      : _trace = FirebasePerformance.instance.newTrace(name);
  final Trace _trace;
  @override
  Future<void> start() => _trace.start();
  @override
  void attribute(String name, String value) => _trace.putAttribute(name, value);
  @override
  void metric(String name, int value) => _trace.setMetric(name, value);
  @override
  Future<void> stop() => _trace.stop();
}

enum MSXLoadOutcome { success, error, cancelled, timeout, background }

/// 页面加载统计入口。只接受由路由表/代码白名单产生的页面标识。
/// 与原生策略一致：Debug 可采集，iOS Profile 不采集，不强行开启 SDK。
class MSXPagePerformance with WidgetsBindingObserver {
  MSXPagePerformance({
    required this.traceFactory,
    required this.enabled,
    this.timeout = const Duration(seconds: 60),
    MSXFirebaseTraceContext Function()? contextProvider,
    Stopwatch Function()? stopwatchFactory,
  })  : contextProvider = contextProvider ?? MSXFirebaseTraceContext.current,
        stopwatchFactory = stopwatchFactory ?? Stopwatch.new;

  static final instance = MSXPagePerformance(
    traceFactory: _FirebaseLoadTrace.new,
    enabled: () =>
        isCollectionAllowed(firebaseInitialized: Firebase.apps.isNotEmpty),
  );

  /// 页面 Trace 的构建采集策略；不覆盖 SDK 原生或运行时采集开关。
  static bool isCollectionAllowed({required bool firebaseInitialized}) =>
      !(defaultTargetPlatform == TargetPlatform.iOS && kProfileMode) &&
      firebaseInitialized;

  final MSXLoadTrace Function(String name) traceFactory;
  final bool Function() enabled;
  final Duration timeout;
  final MSXFirebaseTraceContext Function() contextProvider;
  final Stopwatch Function() stopwatchFactory;
  final Set<MSXPageLoad> _active = {};
  bool _observing = false;
  bool _background = false;

  /// 启动时注册一次；页面本身不注册全局监听。
  void initialize() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
  }

  MSXPageLoad? begin(
    String page, {
    required String kind,
    void Function(int elapsedMs, MSXLoadOutcome outcome)? onFinished,
  }) {
    if (_background) return null;
    try {
      if (enabled()) {
        final load = MSXPageLoad._(this, page, kind, onFinished: onFinished);
        _active.add(load);
        return load;
      }
    } catch (error) {
      reportFailure(error);
    }
    if (onFinished == null) return null;
    // 调试看板沿用同一计时和生命周期，可以独立于 Firebase 采集。
    final load =
        MSXPageLoad._(this, page, kind, onFinished: onFinished, upload: false);
    _active.add(load);
    return load;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _background = false;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _background = true;
      for (final load in _active.toList()) {
        load.finish(MSXLoadOutcome.background);
      }
    }
  }

  void dispose() {
    for (final load in _active.toList()) {
      load.finish(MSXLoadOutcome.cancelled);
    }
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    _observing = false;
  }

  /// 不记录异常消息、URL 或参数，避免第三方异常携带敏感内容。
  static void reportFailure(Object error) {
    debugPrint('[PagePerformance] SDK operation failed: ${error.runtimeType}');
  }
}

/// 每次展示独立计时，保证先 start 后 stop；提前退出/超时也释放原生 Trace。
class MSXPageLoad {
  MSXPageLoad._(
    this._owner,
    String page,
    String kind, {
    required void Function(int elapsedMs, MSXLoadOutcome outcome)? onFinished,
    bool upload = true,
  })  : _trace = upload ? _owner.traceFactory(traceName(page, kind)) : null,
        _page = page,
        _kind = kind,
        _context = upload ? _owner.contextProvider() : null,
        _onFinished = onFinished,
        _clock = _owner.stopwatchFactory()..start() {
    final trace = _trace;
    if (trace != null) _started = _start(trace);
    _timer = Timer(_owner.timeout, () => finish(MSXLoadOutcome.timeout));
  }

  final MSXPagePerformance _owner;
  final MSXLoadTrace? _trace;
  final String _page;
  final String _kind;
  final MSXFirebaseTraceContext? _context;
  final Stopwatch _clock;
  final void Function(int elapsedMs, MSXLoadOutcome outcome)? _onFinished;
  late final Future<bool> _started;
  Timer? _timer;
  Future<void>? _finished;
  bool get isFinished => _finished != null;
  int get elapsedMilliseconds => _clock.elapsedMilliseconds;

  /// 保留可读名称；长路由使用稳定校验后缀防止截断碰撞，满足 SDK 100 字符限制。
  static String traceName(String page, String kind) {
    var tracePage = page;
    if (kind == 'web') {
      // Trace 按业务路径聚合各语言，page 属性仍保留完整脱敏路径用于筛选。
      tracePage = msxWebPerformancePathWithoutLocale(page);
    }
    final slug = tracePage == '/'
        ? 'root'
        : tracePage
            .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
            .replaceAll(RegExp(r'^_|_$'), '');
    final name = 'page_${kind}_$slug';
    if (name.length <= 100) return name;
    var hash = 0x811c9dc5;
    for (final unit in tracePage.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    final prefix = name.length > 90 ? name.substring(0, 90) : name;
    return '${prefix}_${hash.toRadixString(16).padLeft(8, '0')}';
  }

  Future<bool> _start(MSXLoadTrace trace) async {
    try {
      await trace.start();
      return true;
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
      return false;
    }
  }

  Future<void> finish(MSXLoadOutcome outcome, {int? elapsedMs}) {
    if (_finished != null) return _finished!;
    _timer?.cancel();
    _clock.stop();
    _owner._active.remove(this);
    final durationMs = elapsedMs ?? elapsedMilliseconds;
    final trace = _trace;
    final finished = _finished = trace == null
        ? Future<void>.value()
        : _stop(trace, _context!, outcome, durationMs);
    _onFinished?.call(durationMs, outcome);
    return finished;
  }

  Future<void> _stop(MSXLoadTrace trace, MSXFirebaseTraceContext context,
      MSXLoadOutcome outcome, int elapsedMs) async {
    if (!await _started) return;
    try {
      trace.attribute(
          'page', _page.length <= 100 ? _page : traceName(_page, _kind));
      trace.attribute('kind', _kind);
      trace.attribute('outcome', outcome.name);
      trace.attribute('build_mode', context.buildMode.name);
      trace.attribute('app_env', context.appEnv.name);
      // 自定义耗时统一用整数毫秒；不把异步平台通道等待计入该指标。
      trace.metric('load_time_ms', elapsedMs);
    } catch (error) {
      MSXPagePerformance.reportFailure(error);
    } finally {
      try {
        await trace.stop();
      } catch (error) {
        MSXPagePerformance.reportFailure(error);
      }
    }
  }
}
