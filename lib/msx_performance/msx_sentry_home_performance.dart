import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sentry/sentry.dart';

import '../msx_env_config.dart';
import 'msx_sentry_error_monitor.dart';
import 'msx_sentry_network_metrics.dart';

// 监控失败只记录类型，不让第三方 SDK 异常改变页面或请求结果。
T? _record<T>(T Function() operation) {
  try {
    return operation();
  } catch (error) {
    debugPrint('[SentryHome] recording failed: ${error.runtimeType}');
    return null;
  }
}

Future<void> _finishSpan(ISentrySpan span, {DateTime? endTimestamp}) async {
  try {
    await span.finish(endTimestamp: endTimestamp);
  } catch (error) {
    debugPrint('[SentryHome] finish failed: ${error.runtimeType}');
  }
}

/// 页面首屏手动采集，首页保留原有配置；异常与现有 Crashlytics 并行上报。
class MSXSentryHomePerformance {
  MSXSentryHomePerformance({
    required this.enabled,
    required this.startTransaction,
    this.idleDelay = const Duration(seconds: 2),
    this.timeout = const Duration(seconds: 30),
    this.maxRequests = 80,
    this.onHttpFailure,
    this.pagePath = homePath,
    this.pageName = '首页',
    String? Function()? userIdProvider,
    Stopwatch Function()? stopwatchFactory,
  })  : userIdProvider = userIdProvider ?? (() => null),
        stopwatchFactory = stopwatchFactory ?? Stopwatch.new;

  static final instance = MSXSentryHomePerformance(
    enabled: () => Sentry.isEnabled,
    startTransaction: () =>
        Sentry.startTransaction(homePath, 'business.first_screen'),
    onHttpFailure: (path, status, outcome, uid, method) => unawaited(
        MSXSentryErrorMonitor.instance
            .captureHttp(path, status, outcome, uid, method: method)),
  );

  static const homePath = '/main/home';
  static const pagePaths = {
    homePath,
    '/main/market',
    '/main/trade',
    '/main/assets',
    '/main/wallet',
    '/k-line-main',
    '/stock-k-line',
    '/on-chain-k-line',
    '/k-line-fullscreen',
  };

  /// 保留可见页面，而不是最后结束的请求。请求句柄在开始时锁定归属。
  static MSXSentryHomePerformance? foreground;

  /// 路由切换与可见性回调可能相差一帧，不把新页面异常记到旧 Tab。
  static String pagePathForRoute(String route, {String mainRoute = '/'}) {
    final page = foreground?.pagePath;
    return page != null &&
            (page == route || (route == mainRoute && page.startsWith('/main/')))
        ? page
        : route;
  }

  static final Object _loadZoneKey = Object();
  static final Object _boundZoneKey = Object();
  static MSXSentryHomeLoad? get currentLoad =>
      Zone.current[_boundZoneKey] == true
          ? Zone.current[_loadZoneKey] as MSXSentryHomeLoad?
          : foreground?._active;
  void activate() => foreground = this;
  void deactivate() {
    if (identical(foreground, this)) foreground = null;
  }

  final String pagePath, pageName;
  MSXSentryHomeLoad? _prepared;

  /// Tab 选择事件早于下一帧的 Widget 更新，先开启采集以覆盖事件触发的刷新。
  void prepare() {
    final previous = foreground;
    if (previous != null && !identical(previous, this)) {
      previous._active?.finish('cancelled');
    }
    activate();
    _prepared = begin(trigger: 'tab_return');
  }

  void discardPrepared() {
    _prepared?.finish('cancelled');
    _prepared = null;
  }

  MSXSentryHomeLoad? beginObserved(String trigger) =>
      _record<MSXSentryHomeLoad?>(() {
        final prepared = _prepared;
        _prepared = null;
        if (prepared != null &&
            !prepared.isFinished &&
            prepared.userId == currentUserId) {
          return prepared;
        }
        return begin(trigger: trigger);
      });

  /// 业务更新完成后结束数据计时；异步任务固定使用开始时的加载实例。
  static Future<T> observePageData<T>(String label, Future<T> Function() action,
      {Set<String>? pages, bool once = false}) async {
    final candidate = currentLoad;
    final load = pages == null || pages.contains(candidate?.owner.pagePath)
        ? candidate
        : null;
    final activity = load != null && (!once || load._initialData.add(label))
        ? load.activity(label)
        : null;
    try {
      return await runZoned(action,
          zoneValues: {_loadZoneKey: load, _boundZoneKey: true});
    } catch (_) {
      activity?.finish(outcome: 'error');
      rethrow;
    } finally {
      activity?.finish();
    }
  }

  /// 由页面观察器注入真实的绘制帧回调；纯 SDK 测试可直接确认边界。
  void Function(MSXSentryHomeLoad load, int revision)? requestDisplayFrame;
  void Function(String trigger)? requestReload;

  /// 下拉刷新从页面观察器开始新一轮，普通重建不会触发。
  void reload() => _record(() => requestReload?.call('pull_refresh'));

  final bool Function() enabled;
  final ISentrySpan Function() startTransaction;
  final Duration idleDelay, timeout;
  final int maxRequests;
  final void Function(
          String path, int? status, String outcome, String? uid, String method)?
      onHttpFailure;
  final Stopwatch Function() stopwatchFactory;

  /// 仅在页面采集边界读取身份；不向全局 Sentry scope 写入账号。
  String? Function() userIdProvider;
  String? get currentUserId => userIdProvider();
  MSXSentryHomeLoad? _active;

  static double sampleRate(String input) {
    final value = double.tryParse(input);
    return value != null && value.isFinite && value >= 0 && value <= 1
        ? value
        : 0.1;
  }

  static Future<void> initialize({
    bool isDebug = kDebugMode,
    String? dsn = const bool.hasEnvironment('SENTRY_DSN')
        ? const String.fromEnvironment('SENTRY_DSN')
        : null,
    Transport? transport,
  }) async {
    // 按实际启动环境限制整个 SDK，阻止手动注入 DSN 的开发/测试包上报。
    final environment = jcEnv;
    if (environment != MSXEnv.pre && environment != MSXEnv.prd) {
      return;
    }
    try {
      final resolvedDsn = dsn ?? (isDebug ? await _bundledDebugDsn() : '');
      if (resolvedDsn.isEmpty) return;
      await Sentry.init((options) {
        configureOptions(
          options,
          dsn: resolvedDsn,
          environment: MSXSentryNetworkMetrics.environmentFor(environment),
          release: const String.fromEnvironment('SENTRY_RELEASE'),
          rate: const String.fromEnvironment('SENTRY_TRACES_SAMPLE_RATE',
              defaultValue: '0.1'),
        );
        if (transport != null) options.transport = transport;
      });
    } catch (error) {
      // 配置错误不得阻止启动，且不输出可能包含 DSN 的异常正文。
      debugPrint('[SentryHome] initialization failed: ${error.runtimeType}');
    }
  }

  static Future<String> _bundledDebugDsn() async {
    final config = jsonDecode(
        await rootBundle.loadString('config/sentry.build.json', cache: false));
    final dsn = config is Map<String, dynamic> ? config['SENTRY_DSN'] : null;
    return dsn is String ? dsn : '';
  }

  /// 纯 Dart 手动 transaction 模式；不安装 isolate 错误处理或自动采集。
  static void configureOptions(
    SentryOptions options, {
    required String dsn,
    String? environment,
    String release = '',
    String rate = '0.1',
  }) {
    options
      ..dsn = dsn
      ..environment = environment ?? MSXSentryNetworkMetrics.environmentFor(jcEnv)
      ..release = release.isEmpty ? null : release
      ..debug = false
      ..sendDefaultPii = false
      ..maxBreadcrumbs = 0
      ..traceLifecycle = SentryTraceLifecycle.static
      ..tracesSampleRate = sampleRate(rate)
      ..beforeSend = MSXSentryErrorMonitor.beforeSend
      ..beforeSendMetric = MSXSentryNetworkMetrics.beforeSend
      ..beforeSendTransaction = ((event, hint) {
        if (!pagePaths.contains(event.transaction)) return null;
        // 使用加载开始时的 UID 快照，覆盖 scope 中可能残留的其他账号资料。
        // 仅明确上传 UID 和网络出口 IP，不开启其他默认个人资料采集。
        event.user = SentryUser(id: event.tags?['uid'], ipAddress: '{{auto}}');
        return event;
      });
    // 保留 SDK 的 Metrics 初始化和批量发送，异常继续由应用显式采集。
    for (final integration
        in options.integrations.whereType<IsolateErrorIntegration>().toList()) {
      options.removeIntegration(integration);
    }
    options.tracePropagationTargets.clear();
  }

  MSXSentryHomeLoad? begin({String trigger = 'initial'}) =>
      _record<MSXSentryHomeLoad?>(() {
        _active?.finish('cancelled');
        if (!enabled()) return null;
        final load =
            MSXSentryHomeLoad._(this, startTransaction(), currentUserId);
        _record(() => load.span.setTag(
            'trigger',
            const [
              'initial',
              'tab_return',
              'resume',
              'identity_change',
              'pull_refresh'
            ].contains(trigger)
                ? trigger
                : 'initial'));
        return _active = load;
      });

  MSXSentryHomeActivity? beginData(String label) =>
      _record<MSXSentryHomeActivity?>(() => _active?.activity(label));

  Future<T> observeData<T>(String label, Future<T> Function() action) async {
    final activity = beginData(label);
    try {
      return await action();
    } catch (_) {
      activity?.finish(outcome: 'error');
      rethrow;
    } finally {
      activity?.finish();
    }
  }

  // 全量采集只上传归一化路径，不上传查询参数、动态编号、地址或长串。
  // 与既有网络监控规则一致，在本模块处理，不更改实际业务请求。
  static String _safeRequestPath(String path, String method) {
    final uri = Uri.tryParse(path);
    if (uri == null || !uri.path.startsWith('/')) return '/:unknown';
    // 明确参数位置后再脱敏，短 ID 也不能依赖长度/纯数字猜测。
    final parameterRoute = RegExp(
        r'^(/ex/invite/invite-code/(?:remark|default)|/ex/invite/partner/(?:performance/balance/total|future-position))/[^/]+$');
    final match = parameterRoute.firstMatch(uri.path) ??
        (method == 'DELETE'
            ? RegExp(r'^(/ex/invite/invite-code)/[^/]+$').firstMatch(uri.path)
            : null);
    if (match != null) return '${match.group(1)}/:id';
    final segments = uri.pathSegments.map((segment) {
      if (segment.contains('@') ||
          RegExp(r'^\d+$').hasMatch(segment) ||
          segment.length >= 24 ||
          RegExp(r'^[0-9a-fA-F-]{16,}$').hasMatch(segment)) {
        return ':id';
      }
      return segment;
    });
    return Uri(pathSegments: ['', ...segments]).path;
  }

  MSXSentryHomeRequest? request(String path, String method) {
    return _record<MSXSentryHomeRequest?>(() {
      final load = _active;
      if (load != null && load.userId != currentUserId) {
        // 登录事件异步到达前，先截断旧身份观察，绝不把新账号请求记给旧账号。
        load.finish('identity_changed');
        return null;
      }
      return load?.request(_safeRequestPath(path, method), method);
    });
  }
}

/// 首帧、加载期间 HTTP 和模型就绪后绘制帧分别记录；不代表图片或持续 WS 已完成。
class MSXSentryHomeLoad {
  MSXSentryHomeLoad._(this.owner, this.span, this.userId) {
    _clock.start();
    _record(() {
      span.setTag('page', owner.pagePath.split('/').last);
      span.setTag('page.path', owner.pagePath);
      span.setTag('page.name', owner.pageName);
      span.setTag('ready_scope', 'observed_http_and_models');
      tagIdentity(span);
    });
    _deadline = Timer(owner.timeout, () => finish('timeout'));
  }

  final MSXSentryHomePerformance owner;
  final ISentrySpan span;
  final String? userId;

  /// 根加载和每个 HTTP span 使用同一个身份快照，便于直接按 UID 筛选接口。
  void tagIdentity(ISentrySpan target) {
    if (userId != null) target.setTag('uid', userId!);
    target.setTag(
        'login_state', userId == null ? 'anonymous' : 'authenticated');
  }

  final Set<MSXSentryHomeActivity> _activities = {};
  final Set<String> _initialData = {};
  int _revision = 0;
  int? _dataReadyMs;
  DateTime? _displayedAt;
  Map<String, int>? _displayMetrics;
  int _dataCount = 0;
  bool _activityLimited = false;

  late final Stopwatch _clock = owner.stopwatchFactory()..start();
  final Set<MSXSentryHomeRequest> _pending = {};
  late final Timer _deadline;
  Timer? _idle;
  bool _frame = false, _finished = false, _failed = false;
  int _requests = 0;

  bool get isFinished => _finished;

  void firstFrame() {
    if (_frame || _finished) return;
    _frame = true;
    _record(() => span.setMeasurement(
        owner.pagePath == MSXSentryHomePerformance.homePath
            ? 'home.first_frame'
            : 'page.first_frame',
        _clock.elapsedMilliseconds,
        unit: DurationSentryMeasurementUnit.milliSecond));
    _probeDisplayFrame();
  }

  MSXSentryHomeRequest? request(String path, [String method = 'GET']) {
    if (_finished || _requests >= owner.maxRequests) return null;
    _requests++;
    _invalidate();
    final request = MSXSentryHomeRequest._(
        this,
        span.startChild('http.client', description: '$method $path'),
        path,
        method);
    _record(() {
      tagIdentity(request.span);
      request.span.setTag('page.path', owner.pagePath);
    });
    _pending.add(request);
    return request;
  }

  /// 活动开始即使原候选帧失效，防止延后创建的模型任务被提前漏计。
  void _invalidate() {
    _revision++;
    _displayedAt = null;
    _displayMetrics = null;
    _idle?.cancel();
  }

  MSXSentryHomeActivity? activity(String label) =>
      _record<MSXSentryHomeActivity?>(() => _activity(label));

  MSXSentryHomeActivity? _activity(String label) {
    if (_finished) return null;
    if (_activities.length >= 128 || _dataCount >= 160) {
      _activityLimited = true;
      return null;
    }
    _invalidate();
    _dataCount++;
    final child = span.startChild('business.data', description: label);
    _record(() {
      tagIdentity(child);
      child.setTag('page.path', owner.pagePath);
    });
    final activity = MSXSentryHomeActivity._(this, child);
    _activities.add(activity);
    return activity;
  }

  void _probeDisplayFrame() {
    if (_finished || !_frame || _pending.isNotEmpty || _activities.isNotEmpty) {
      return;
    }
    _dataReadyMs = _clock.elapsedMilliseconds;
    final callback = owner.requestDisplayFrame;
    if (callback == null) {
      displayedFrame(_revision);
    } else {
      callback(this, _revision);
    }
  }

  /// 接口和模型状态应用后，实际 post-frame 到达才确认首屏；不等待图片等资源。
  /// 2 秒空闲只用于排除迟到任务，不进入根 span 的结束时间和首屏指标。
  void displayedFrame(int revision) {
    if (_finished ||
        revision != _revision ||
        !_frame ||
        _pending.isNotEmpty ||
        _activities.isNotEmpty) {
      return;
    }
    final elapsed = _clock.elapsedMilliseconds;
    final ready = _dataReadyMs ?? 0;
    _displayedAt = DateTime.now().toUtc();
    _displayMetrics = {
      'business.first_screen': elapsed,
      'business_first_screen': elapsed,
      'business_data_ready': _dataReadyMs ?? 0,
      'business.render': elapsed - ready,
      'business_render': elapsed - ready,
    };
    _idle?.cancel();
    _idle = Timer(owner.idleDelay, () => finish(_failed ? 'error' : 'settled'));
  }

  void finish(String outcome) {
    if (_finished) return;
    _finished = true;
    _clock.stop();
    _idle?.cancel();
    _deadline.cancel();
    if (identical(owner._active, this)) owner._active = null;
    // 退出、后台和超时都结束在途 span，迟到响应不再影响下一轮首页统计。
    for (final request in _pending.toList()) {
      request.finish(outcome: outcome, reportFailure: false);
    }
    for (final activity in _activities.toList()) {
      activity.finish(outcome: outcome);
    }
    _record(() {
      if (_displayedAt != null &&
          (outcome == 'settled' || outcome == 'error')) {
        for (final metric in _displayMetrics!.entries) {
          span.setData(metric.key, metric.value);
          span.setMeasurement(metric.key, metric.value,
              unit: DurationSentryMeasurementUnit.milliSecond);
        }
      }
      span.setData('data_task_count', _dataCount);
      span.setTag('outcome', outcome);
      span.setTag('capture_limited',
          (_requests >= owner.maxRequests || _activityLimited).toString());
      span.setData('request_count', _requests);
      span.setData('observation_ms', _clock.elapsedMilliseconds);
      span.status = outcome == 'settled'
          ? const SpanStatus.ok()
          : outcome == 'timeout'
              ? const SpanStatus.deadlineExceeded()
              : outcome == 'error'
                  ? const SpanStatus.internalError()
                  : const SpanStatus.cancelled();
    });
    unawaited(_finishSpan(span,
        endTimestamp:
            outcome == 'settled' || outcome == 'error' ? _displayedAt : null));
  }
}

class MSXSentryHomeRequest {
  MSXSentryHomeRequest._(this.load, this.span, this.path, this.method);
  final MSXSentryHomeLoad load;
  final ISentrySpan span;
  final String path;
  final String method;
  bool _finished = false;

  void finish(
      {int? status, String outcome = 'complete', bool reportFailure = true}) {
    if (_finished) return;
    _finished = true;
    final failed = outcome != 'complete' || status == null || status >= 400;
    if (reportFailure &&
        (outcome == 'error' || outcome == 'timeout' || (status ?? 0) >= 400)) {
      _record(() => load.owner.onHttpFailure
          ?.call(path, status, outcome, load.userId, method));
    }
    load._failed |= failed;
    _record(() {
      span.setData('http.request.method', method);
      if (status != null) span.setData('http.response.status_code', status);
      span.setTag('outcome', outcome);
      span.status = outcome == 'timeout'
          ? const SpanStatus.deadlineExceeded()
          : outcome == 'cancelled' || outcome == 'background'
              ? const SpanStatus.cancelled()
              : failed
                  ? const SpanStatus.internalError()
                  : const SpanStatus.ok();
      if (!load._finished) {
        load.span.setMeasurement(
            'home.http_last_complete', load._clock.elapsedMilliseconds,
            unit: DurationSentryMeasurementUnit.milliSecond);
      }
    });
    load._pending.remove(this);
    unawaited(_finishSpan(span));
    load._probeDisplayFrame();
  }
}

/// 数据任务的轻量句柄，永远不更改业务 Future 的返回值或错误。
class MSXSentryHomeActivity {
  MSXSentryHomeActivity._(this.load, this.span);
  final MSXSentryHomeLoad load;
  final ISentrySpan span;
  bool _finished = false;

  void finish({String outcome = 'complete'}) {
    if (_finished) return;
    _finished = true;
    load._activities.remove(this);
    load._failed |= outcome != 'complete';
    _record(() {
      span.setTag('outcome', outcome);
      span.status = outcome == 'complete'
          ? const SpanStatus.ok()
          : outcome == 'error'
              ? const SpanStatus.internalError()
              : const SpanStatus.cancelled();
    });
    unawaited(_finishSpan(span));
    load._probeDisplayFrame();
  }
}

/// 附加元数据观察，不改变公共请求层的鉴权、重试、响应、错误或日志。
class MSXSentryHomeInterceptor extends Interceptor {
  MSXSentryHomeInterceptor([this.performance]);
  final MSXSentryHomePerformance? performance;
  final _requests = Expando<MSXSentryHomeRequest>();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final load = MSXSentryHomePerformance.currentLoad;
    final owner =
        performance ?? load?.owner ?? MSXSentryHomePerformance.foreground;
    // Zone 中的旧加载不能借用同一页面新一轮的活动实例。
    if (performance != null ||
        (Zone.current[MSXSentryHomePerformance._boundZoneKey] != true &&
            load == null) ||
        (load != null && identical(owner?._active, load))) {
      _requests[options] = owner?.request(options.uri.path, options.method);
    }
    handler.next(options);
  }

  @override
  void onResponse(
      Response<dynamic> response, ResponseInterceptorHandler handler) {
    _requests[response.requestOptions]?.finish(status: response.statusCode);
    _requests[response.requestOptions] = null;
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final timedOut = const [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ].contains(err.type);
    final outcome = err.type == DioExceptionType.cancel
        ? 'cancelled'
        : timedOut
            ? 'timeout'
            : 'error';
    _requests[err.requestOptions]
        ?.finish(status: err.response?.statusCode, outcome: outcome);
    _requests[err.requestOptions] = null;
    handler.next(err);
  }
}
