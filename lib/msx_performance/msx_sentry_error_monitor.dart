import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sentry/sentry.dart';

/// 手动错误采集与既有 Crashlytics 并行；不安装第二套自动错误集成。
class MSXSentryErrorMonitor {
  static final instance = MSXSentryErrorMonitor();
  static const _qaBusiness500 = 'api.qa.biz500';

  String? Function() userIdProvider = () => null;
  String Function() pagePathProvider = () => '/unknown';
  bool _installed = false;

  void installHandlers() {
    if (_installed) return;
    _installed = true;
    final previousFlutter = FlutterError.onError;
    final previousDart = PlatformDispatcher.instance.onError;
    FlutterError.onError =
        (details) => forwardFlutter(details, previousFlutter);
    PlatformDispatcher.instance.onError =
        (error, stack) => forwardDart(error, stack, previousDart);
  }

  void forwardFlutter(
      FlutterErrorDetails details, FlutterExceptionHandler? next) {
    unawaited(captureUnhandled(details.exception, details.stack,
        source: 'flutter.framework'));
    next?.call(details);
  }

  bool forwardDart(
      Object error, StackTrace stack, bool Function(Object, StackTrace)? next) {
    unawaited(captureUnhandled(error, stack, source: 'dart.unhandled'));
    return next?.call(error, stack) ?? false;
  }

  Future<void> captureUnhandled(Object error, StackTrace? stack,
      {required String source}) async {
    if (!Sentry.isEnabled) return;
    try {
      // 在异步 SDK 排队前读取快照，退出/换账号不会覆盖旧事件的 UID。
      final uid = userIdProvider();
      final page = pagePathProvider();
      await Sentry.captureException(
        ThrowableMechanism(Mechanism(type: source, handled: false), error),
        stackTrace: stack,
        withScope: (scope) async {
          await scope.clear();
          await scope.setTag('monitor.source', source);
          await scope.setTag('page.path', page);
          await scope.setUser(SentryUser(id: uid, ipAddress: '{{auto}}'));
        },
      );
    } catch (failure) {
      debugPrint('[SentryError] capture failed: ${failure.runtimeType}');
    }
  }

  Future<void> captureHttp(
      String path, int? status, String outcome, String? uid,
      {String pagePath = '/main/home', String method = 'GET'}) async {
    if (!Sentry.isEnabled) return;
    try {
      final failure = outcome == 'complete' ? 'http_error' : outcome;
      final source = pagePath == '/main/home' ? 'home.http' : 'page.http';
      final event = SentryEvent(
        level: SentryLevel.error,
        user: SentryUser(id: uid, ipAddress: '{{auto}}'),
        tags: {
          'monitor.source': source,
          'page.path': pagePath,
          'http.path': path,
          'http.method': method,
          'http.outcome': failure,
          if (status != null) 'http.status_code': '$status',
        },
        fingerprint: source == 'home.http'
            ? [source, path, failure, '${status ?? 0}']
            : [source, pagePath, method, path, failure, '${status ?? 0}'],
        exceptions: [
          SentryException(
            type: source == 'home.http' ? 'HomeHttpFailure' : 'PageHttpFailure',
            value: '$method $path: $failure (${status ?? 0})',
            mechanism: Mechanism(type: source, handled: true),
          ),
        ],
      );
      await Sentry.captureEvent(event, withScope: (scope) => scope.clear());
    } catch (failure) {
      debugPrint('[SentryError] HTTP capture failed: ${failure.runtimeType}');
    }
  }

  Future<void> captureQaBusiness500({
    required String method,
    required Uri? endpoint,
  }) async {
    try {
      await Sentry.captureEvent(
        SentryEvent(
          level: SentryLevel.error,
          environment: 'qa',
          fingerprint: const [_qaBusiness500],
          tags: {
            'monitor.source': _qaBusiness500,
            'business.response_code': '500',
            'http.status_code': '200',
            'http.method': method,
            if (endpoint != null) 'http.endpoint': endpoint.toString(),
          },
        ),
        withScope: (scope) => scope.clear(),
      );
    } catch (error) {
      debugPrint('[SentryError] QA business 500 capture failed: ${error.runtimeType}');
    }
  }

  /// 只允许本模块的事件。重建传输事件，排除错误正文、请求和全局附加数据。
  static SentryEvent? beforeSend(SentryEvent event, Hint hint) {
    final source = event.tags?['monitor.source'];
    if (source == _qaBusiness500 && event.environment == 'qa') {
      final tags = event.tags!;
      return SentryEvent(
        eventId: event.eventId,
        timestamp: event.timestamp,
        environment: event.environment,
        release: event.release,
        level: SentryLevel.error,
        message: SentryMessage('MSX QA 业务 code=500'),
        fingerprint: const [_qaBusiness500],
        tags: {
          'monitor.source': _qaBusiness500,
          'business.response_code': '500',
          'http.status_code': '200',
          if (tags['http.method'] != null) 'http.method': tags['http.method']!,
          if (tags['http.endpoint'] != null)
            'http.endpoint': tags['http.endpoint']!,
        },
      );
    }
    if (!const ['flutter.framework', 'dart.unhandled', 'home.http', 'page.http']
        .contains(source)) {
      return null;
    }
    final tags = <String, String>{};
    final uid = event.user?.id;
    tags['login_state'] = uid == null ? 'anonymous' : 'authenticated';
    if (uid != null) tags['uid'] = uid;
    for (final key in const [
      'monitor.source',
      'page.path',
      'http.path',
      'http.method',
      'http.outcome',
      'http.status_code'
    ]) {
      final value = event.tags?[key];
      if (value != null) tags[key] = value;
    }
    final exceptions = (event.exceptions ?? []).map((exception) {
      final frames = exception.stackTrace?.frames
          .map((frame) {
            final path = frame.fileName ?? frame.absPath ?? '';
            final file = path.split('?').first.split('/').last;
            return SentryStackFrame(
              fileName: RegExp(r'^[a-zA-Z0-9_.-]+\.dart$').hasMatch(file)
                  ? file
                  : null,
              function: frame.function,
              lineNo: frame.lineNo,
              colNo: frame.colNo,
              inApp: frame.inApp,
              instructionAddr: _address(frame.instructionAddr),
              imageAddr: _address(frame.imageAddr),
            );
          })
          .where((frame) =>
              frame.fileName != null || frame.instructionAddr != null)
          .toList();
      return SentryException(
        type: exception.type,
        value: (source == 'home.http' || source == 'page.http')
            ? '${tags['http.method'] ?? 'GET'} ${tags['http.path']}: ${tags['http.outcome']} (${tags['http.status_code'] ?? 0})'
            : 'Unhandled $source error; message omitted',
        mechanism: Mechanism(
            type: source!,
            handled: (source == 'home.http' || source == 'page.http')),
        stackTrace: frames == null ? null : SentryStackTrace(frames: frames),
      );
    }).toList();
    return SentryEvent(
      eventId: event.eventId,
      timestamp: event.timestamp,
      environment: event.environment,
      release: event.release,
      platform: event.platform,
      sdk: event.sdk,
      // AOT 地址帧所需的 SDK 代码镜像信息；不含异常对象和业务数据。
      debugMeta: event.debugMeta,
      level: SentryLevel.error,
      transaction: tags['page.path'],
      tags: tags,
      user: SentryUser(id: event.user?.id, ipAddress: '{{auto}}'),
      fingerprint: (source == 'home.http' || source == 'page.http')
          ? event.fingerprint
          : null,
      exceptions: exceptions,
    );
  }

  static String? _address(String? value) =>
      value != null && RegExp(r'^0x[0-9a-fA-F]+$').hasMatch(value)
          ? value
          : null;
}
