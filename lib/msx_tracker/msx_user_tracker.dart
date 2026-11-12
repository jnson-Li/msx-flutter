import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart';
import 'package:flutter_archive/flutter_archive.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_tracker/msx_write_txt.dart';
import 'package:msx/msx_tracker/msx_log_file_store.dart';
import 'package:msx/msx_tracker/msx_log_queue.dart';
import 'package:msx/msx_tracker/msx_log_recorder.dart';
import 'package:msx/msx_tracker/msx_rwa_profit_diagnostics.dart';
import 'package:msx/msx_tracker/msx_rwa_balance_diagnostics.dart';
import 'package:sqflite/sqflite.dart' as sqlite;
import 'package:msx/msx_common/logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';
import 'package:synchronized/synchronized.dart';

import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

export 'package:msx/msx_tracker/msx_log_recorder.dart' show MSXLogWriteResult, MSXLogWriteStatus, MSXLogFailure;

const String Request_Api_Post = 'post';
const String Request_Api_Get = 'get';
const String Request_Api_Delete = 'delete';
const String Socket_Behavior_Event = 'socket_behavior_event';

// API 诊断事件可能来自成功、失败或附加元数据；递归删除响应正文相关字段，
// 防止业务响应经任一事件分支进入本地日志归档和后续上传。
Object? _withoutApiResponseBodies(Object? value) {
  if (value is Map) {
    final sanitized = <String, dynamic>{};
    value.forEach((key, nestedValue) {
      final field = key.toString();
      final normalized = field.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final isResponseBody = normalized == 'body' ||
          normalized == 'response' ||
          normalized.contains('responsebody') ||
          normalized == 'responsedata' ||
          normalized == 'responsepayload' ||
          field.contains('响应正文') ||
          field.contains('响应数据') ||
          field.contains('响应内容');
      if (!isResponseBody) {
        sanitized[field] = _withoutApiResponseBodies(nestedValue);
      }
    });
    return sanitized;
  }
  if (value is List) {
    return value.map(_withoutApiResponseBodies).toList();
  }
  return value;
}

///用户轨迹记录
class MSXUserBehaviorTracker {
  static final MSXUserBehaviorTracker _instance = MSXUserBehaviorTracker._internal();

  factory MSXUserBehaviorTracker() => _instance;

  MSXUserBehaviorTracker._internal();

  // 常量配置
  // 日志根目录名称（位于 App Documents 下，用于存储所有行为日志）
  static const String _logRootDirectoryName = 'user_behavior_logs';

  // 缓存已解析的日志根目录，减少频繁的磁盘定位
  Directory? _logRootDir;
  bool _debugLogDirectoryPrinted = false;

  MSXLogQueue? _queue;
  sqlite.DatabaseFactory? _databaseFactory;
  Future<void> Function(MSXBufferedLog)? _beforeQueueWrite;
  Future<void> Function(String)? _beforeArchiveAcknowledge;
  Future<void>? _flushFuture;
  MSXLogAtomicWriter? _atomicWriter;
  Timer? _flushTimer;
  int _acceptedSinceArchive = 0;
  int _writeFailures = 0;
  MSXLogWriteResult? lastWriteFailure;
  String? lastArchiveErrorType;
  DateTime? _lastMaintenanceAt;
  int? _archiveBytes;
  int _archiveBytesAtMaintenance = 0;
  int _queueBytesAtMaintenance = 0;
  DateTime Function() _maintenanceNow = DateTime.now;
  Future<void> Function()? _beforeMaintenance;
  final _performance = <String, int>{};

  /// 仅包含次数与微秒耗时，不含事件正文；write 包含写入锁等待时间。
  Map<String, int> get logPerformance => Map.unmodifiable(_performance);

  @visibleForTesting
  void setMaintenanceHooks({DateTime Function()? now,
      Future<void> Function()? before}) {
    _maintenanceNow = now ?? DateTime.now;
    _beforeMaintenance = before;
    _lastMaintenanceAt = null;
    _archiveBytes = null;
    _performance.clear();
  }

  // 统计执行失败和耗时，不再写回日志链路，避免指标产生递归写入。
  Future<T> _measureLog<T>(String name, Future<T> Function() action) async {
    final watch = Stopwatch()..start();
    var succeeded = false;
    try {
      final result = await action();
      succeeded = true;
      return result;
    } finally {
      watch.stop();
      final elapsed = watch.elapsedMicroseconds;
      _performance.update('${name}_count', (v) => v + 1, ifAbsent: () => 1);
      _performance['${name}_last_us'] = elapsed;
      if (elapsed > (_performance['${name}_max_us'] ?? -1)) {
        _performance['${name}_max_us'] = elapsed;
      }
      if (!succeeded) {
        _performance.update('${name}_failures', (v) => v + 1, ifAbsent: () => 1);
      }
    }
  }

  /// 即使普通调用没有 await，接入方仍可通过该回调观察存储故障/背压。
  /// 回调只包含事件 ID 和失败类别，不包含日志原文。
  void Function(MSXLogWriteResult)? onWriteFailure;

  late final MSXLogRecorder _recorder = MSXLogRecorder(
    persist: (record) => _measureLog('write', () =>
        _fileLock.synchronized(() async {
          await _beforeQueueWrite?.call(record);
          final queue = await _ensureQueue();
          await queue.enqueue(record, _maxLogSizeBytes.floor());
        })),
    // 已排队事件共享事务；仍逐条执行测试/诊断钩子，保持写入失败的可观察性。
    persistBatch: (records) => _measureLog('write', () =>
        _fileLock.synchronized(() async {
          for (final record in records) {
            await _beforeQueueWrite?.call(record);
          }
          final queue = await _ensureQueue();
          await queue.enqueueBatch(records, _maxLogSizeBytes.floor());
        })),
    onFailure: _reportWriteFailure,
    onPersisted: () {
      if (++_acceptedSinceArchive >= 20) {
        _acceptedSinceArchive = 0;
        unawaited(_flushBufferToFile2());
      }
    },
  );

  @visibleForTesting
  int get bufferedLogCount => _recorder.bufferedCount;
  @visibleForTesting
  int get bufferedLogBytes => _recorder.bufferedBytes;
  @visibleForTesting
  int? get cachedArchiveBytesForTest => _archiveBytes;
  @visibleForTesting
  void setAtomicLogWriter(MSXLogAtomicWriter? writer) => _atomicWriter = writer;
  @visibleForTesting
  void setQueueWriteHook(Future<void> Function(MSXBufferedLog)? hook) => _beforeQueueWrite = hook;
  @visibleForTesting
  void setArchiveAcknowledgeHook(Future<void> Function(String)? hook) => _beforeArchiveAcknowledge = hook;
  @visibleForTesting
  void setLogDatabaseFactory(sqlite.DatabaseFactory factory) => _databaseFactory = factory;
  @visibleForTesting
  Future<int> pendingLogCount() => _fileLock.synchronized(() async => (await _ensureQueue()).pendingCount);
  /// 显式刷新保持立即维护的原契约；周期/批量归档使用低频策略。
  Future<void> flushLogs({bool forceMaintenance = true}) async {
    if (forceMaintenance) {
      await _flushFuture;
      _lastMaintenanceAt = null;
    }
    await _flushBufferToFile2();
  }
  @visibleForTesting
  Future<MSXLogWriteResult> enqueueLogForTest(Map<String, dynamic> event) => recordEvent(event);

  // 全部归档与持久化队列共用 300 MiB 磁盘预算；不再对单个小时单独淘汰。
  // SQLite 页和事务日志有少量临时开销；只回收已归档文件，未归档记录不会被容量清理删除。
  num _maxLogSizeBytes = 300 * 1024 * 1024;
  num get maxLogSize => _maxLogSizeBytes;
  set maxLogSize(num megabytes) {
    if (!megabytes.isFinite || megabytes <= 0) throw ArgumentError('Size error');
    _maxLogSizeBytes = megabytes * 1024 * 1024;
    _lastMaintenanceAt = null;
  }

  // 路由观察器（用于自动页面追踪）
  final MSX_AutoRouteObserver _routeObserver = MSX_AutoRouteObserver();

  /// 获取路由观察器实例
  RouteObserver<PageRoute> get routeObserver => _routeObserver;

  // SQLite 接收互斥锁；文件归档和清理由独立的 _archiveLock 管理。
  final _fileLock = Lock();
  // 文件归档和清理独立串行，SQLite 接收不再等待文件写入或目录扫描。
  final _archiveLock = Lock();
  Future<T> _withLogFiles<T>(Future<T> Function() action) =>
      _archiveLock.synchronized(() => _fileLock.synchronized(action));

  // 临时目录提供者（用于依赖注入，方便测试）
  Future<Directory> Function()? _tempDirectoryProvider;

  // 应用文档目录提供者（用于测试环境重定向目录）
  Future<Directory> Function()? _applicationDocumentsDirectoryProvider;

  // 目录压缩委托（用于测试环境绕过原生插件）
  Future<void> Function({required Directory sourceDir, required File zipFile})?
      _zipDirectoryDelegate;

  // 供调试/自测时重定向日志根目录到指定路径
  Future<void> debugOverrideLogRootDirectory(Directory? directory) async {
    await _withLogFiles(() async {
      await _queue?.close();
      _queue = null;
      _logRootDir = directory;
      _lastMaintenanceAt = null;
      _archiveBytes = null;
    });
  }

  /// 设置临时目录提供者（用于测试环境）
  ///
  /// 生产环境：使用默认的 getTemporaryDirectory()
  /// 测试环境：可以注入自定义路径，避免依赖原生插件
  void setTempDirectoryProvider(Future<Directory> Function()? provider) {
    _tempDirectoryProvider = provider;
  }

  /// 设置应用文档目录提供者（用于测试环境）
  ///
  /// 生产环境：使用默认的 getApplicationDocumentsDirectory()
  /// 测试环境：可以注入自定义路径，以便产物可控
  void setApplicationDocumentsDirectoryProvider(Future<Directory> Function()? provider) {
    _applicationDocumentsDirectoryProvider = provider;
    _logRootDir = null;
  }

  /// 设置目录压缩委托（用于测试环境）
  ///
  /// 生产环境：使用 flutter_archive 的原生实现
  /// 测试环境：可以注入纯 Dart 实现，避免 MissingPluginException
  void setZipDirectoryDelegate(
      Future<void> Function({
        required Directory sourceDir,
        required File zipFile,
      })? delegate) {
    _zipDirectoryDelegate = delegate;
  }

  /// 获取临时目录（支持依赖注入）
  Future<Directory> _getTemporaryDirectory() async {
    try {
      if (_tempDirectoryProvider != null) {
        return await _tempDirectoryProvider!();
      }
      return await getTemporaryDirectory();
    } catch (error) {
      return Directory.systemTemp.createTempSync('user_behavior_logs_');
    }
  }

  // 返回当前缓存的日志根目录
  Directory? debugCurrentLogRootDirectory() => _logRootDir;

  Future<Directory> _ensureLogRootDirectory() async {
    // 持久化队列必须使用稳定的 Documents 路径；失败时不能悄悄切到临时目录，
    // 否则重启后找不到数据却仍向调用方报告“持久化成功”。故障由记录结果明确反馈。
    final existing = _logRootDir;
    if (existing != null) {
      await existing.create(recursive: true);
      return existing;
    }
    final directory = _applicationDocumentsDirectoryProvider != null
        ? await _applicationDocumentsDirectoryProvider!() : await getApplicationDocumentsDirectory();
    final root = Directory(p.join(directory.path, _logRootDirectoryName));
    await root.create(recursive: true);
    return _logRootDir = root;
  }

  Future<MSXLogQueue> _ensureQueue() async {
    if (_queue != null) return _queue!;
    final root = await _ensureLogRootDirectory();
    return _queue = await MSXLogQueue.open(
        p.join('${root.path}_queue', 'pending.sqlite'), _databaseFactory ?? sqlite.databaseFactory);
  }

  static const _memoryLogLimit = 1000;
  static const _memoryLogByteLimit = 4 * 1024 * 1024;
  final _memoryLogs = Queue<MSXBufferedLog>();
  int _memoryLogBytes = 0;
  String? _memoryLogAccount;

  void _clearMemoryLogs() {
    _memoryLogs.clear();
    _memoryLogBytes = 0;
  }

  void _syncMemoryLogAccount() {
    final account = MSXUserInfoManager().userId;
    if (account == _memoryLogAccount) return;
    _clearMemoryLogs();
    _memoryLogAccount = account;
  }

  bool get isMemoryOnly =>
      const bool.fromEnvironment('MSX_DIAGNOSTIC_LOGS_MEMORY_ONLY') ||
      !_isValidArchiveKey(_archiveKeyHex);

  /// 启动时主动恢复上次未完成批次；周期任务兼顾内存失败重试、归档和过期清理。
  Future<void> initialize() async {
    if (isMemoryOnly) {
      if (_archiveKeyHex.isNotEmpty && !_isValidArchiveKey(_archiveKeyHex)) {
        logger.w('诊断归档密钥格式无效，日志仅保存在内存');
      }
      return;
    }
    if (kDebugMode && !_debugLogDirectoryPrinted) {
      final logDirectory = await _ensureLogRootDirectory();
      debugPrint('[MSX诊断日志] 行为日志目录: ${logDirectory.path}');
      _debugLogDirectoryPrinted = true;
    }
    _recorder.resume();
    _lastMaintenanceAt = null;
    _archiveBytes = null;
    await _flushBufferToFile2();
    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_flushBufferToFile2());
    });
  }

  Map<String, dynamic> getBaseInfo() {
    try {
      final headers = <String, dynamic>{};
      final appInfo = MSXAppInfoManager().appInfo ?? MSXAppInfo();
      final userInfo = MSXUserInfoManager().getUserInfo();

      headers['lang'] = MSXLanguageUtils.getHttpApiLanguageCode(appInfo.lang ?? 'en');
      headers['client-code'] = appInfo.clientCode ?? '';
      headers['device-id'] = appInfo.deviceId ?? '';
      headers['uid'] = userInfo?.userId ?? '';
      headers['app-os'] = appInfo.os ?? Platform.operatingSystem;
      headers['os-version'] = Platform.operatingSystemVersion;
      headers['app-version-name'] = appInfo.versionName ?? '';
      headers['app-version-code'] = appInfo.versionCode ?? '';
      headers['app-channel'] = appInfo.appChannel ?? '';
      headers['package-id'] = appInfo.packageId ?? '';
      headers['env-mode'] = appInfo.envMode ?? '';
      headers['root-host'] = appInfo.rootHost ?? '';
      headers['currency'] = appInfo.currency ?? '';
      headers['device-name'] = appInfo.deviceName ?? '';
      headers['user-agent'] = appInfo.userAgent ?? '';
      headers['timezone'] = DateTime.now().timeZoneName;
      headers['timezone-offset'] = DateTime.now().timeZoneOffset.inMinutes;
      headers['locale'] = Platform.localeName;
      try {
        final lineSwitchManager = MSXLineSwitchManager();
        headers['line-name'] = lineSwitchManager.currentLine.name;
        headers['line-app-base-url'] = lineSwitchManager.appBaseUrl;
        headers['line-app-host'] = lineSwitchManager.appHost;
        headers['line-spot-wss-url'] = lineSwitchManager.spotWssUrl;
        headers['line-chain-wss-url'] = lineSwitchManager.onChainWssUrl;
        headers['line-stocks-wss-url'] = lineSwitchManager.stocksWssUrl;
        headers['line-future-ws-url'] = lineSwitchManager.futureWsUrl;
        headers['line-h5-base-url'] = lineSwitchManager.h5BaseUrl;
        headers['line-h5-host'] = lineSwitchManager.h5Host;
        headers['line-web-wallet-base-url'] = lineSwitchManager.webWalletBaseUrl;
      } catch (e) {}

      headers.removeWhere((key, value) {
        if (value == null) return true;
        if (value is String) {
          return value.trim().isEmpty;
        }
        return false;
      });

      return headers;
    } catch (error) {
      if (kDebugMode) {
      }
      return {};
    }
  }

  Map<String, dynamic> _buildBaseInfoEntry() {
    return {
      'entry_type': 'base_info',
      'generated_at': DateTime.now().toIso8601String(),
      'data': getBaseInfo(),
    };
  }

  /// 记录普通事件
  Future<MSXLogWriteResult> trackNormalEvent(
    String eventName, {
    Map<String, dynamic>? extraData,
  }) {
    try {
      final event = {
        'event_type': 'normal_event',
        "event_name": eventName,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 记录页面浏览事件的
  Future<MSXLogWriteResult> trackPageView(String pageName, {bool isDialog = false, Map<String, dynamic>? extraData}) {
    try {
      final event = {
        'event_type': 'page_view',
        'page_name': pageName,
        'isDialog': isDialog,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 记录API请求事件的
  Future<MSXLogWriteResult> trackApiRequest(
    String apiPath, {
    required String method,
    int? statusCode,
    Object? diagnosticResponse,
    dynamic header,
    dynamic requestData,
    Map<String, dynamic>? extraData,
  }) {
    try {
      final response =
          msxRwaBalanceDiagnosticResponse(apiPath, diagnosticResponse) ??
          msxRwaProfitListDiagnosticResponse(apiPath, diagnosticResponse);
      final sanitizedExtraData = _withoutApiResponseBodies(extraData);
      final Map<String, dynamic> mergedExtraData = {
        if (sanitizedExtraData is Map<String, dynamic>) ...sanitizedExtraData,
        if (requestData != null) '请求数据': requestData,
      };
      final event = {
        'event_type': 'api_request',
        'api_path': apiPath,
        'method': method,
        'status_code': statusCode,
        if (response != null) 'diagnostic_response': response,
        "requestData": requestData,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': mergedExtraData.isEmpty ? null : mergedExtraData,
      };
      return recordEvent(event, important: method != Request_Api_Get);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 记录http error的
  Future<MSXLogWriteResult> trackApiRequestError(
    String apiPath, {
    required String method,
    int? statusCode,
    Object? diagnosticResponse,
    dynamic header,
    dynamic error,
    dynamic requestData,
  }) {
    try {
      final response =
          msxRwaBalanceDiagnosticResponse(apiPath, diagnosticResponse) ??
          msxRwaProfitListDiagnosticResponse(apiPath, diagnosticResponse);
      final sanitizedError = _withoutApiResponseBodies(error);
      final event = {
        'event_type': 'api_request_error',
        'api_path': apiPath,
        'method': method,
        if (statusCode != null) 'status_code': statusCode,
        if (response != null) 'diagnostic_response': response,
        "requestData": requestData,
        'timestamp': DateTime.now().toIso8601String(),
        'error_data': sanitizedError
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 记录按钮点击事件
  Future<MSXLogWriteResult> trackButtonClick(
    String buttonName, {
    String? screenName,
    Map<String, dynamic>? extraData,
  }) {
    try {
      final event = {
        'event_type': 'button_click',
        'button_name': buttonName,
        'screen_name': screenName,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 记录用户合约webSocket事件，持仓，委托，资产等
  Future<MSXLogWriteResult> trackUserWebScoketEvent({
    required String topic,
    String? rootHost,
    String? socketType,
    Map<String, dynamic>? extraData,
  }) {
    try {
      final event = {
        'event_type': 'WS信息',
        'topic': topic,
        'socket_type': socketType,
        'rootHost': rootHost,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  Future<MSXLogWriteResult> trackWebSocketInfo({
    String? socketType,
    Map<String, dynamic>? extraData,
  }) {
    try {
      final event = {
        'event_type': 'WS信息',
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 记录自定义事件
  Future<MSXLogWriteResult> trackCustomEvent(
    String eventType, {
    String? customPage,
    Map<String, dynamic>? eventData,
  }) {
    try {
      final event = {
        'event_type': eventType,
        "customPage": customPage,
        'timestamp': DateTime.now().toIso8601String(),
        'event_data': eventData,
      };
      return recordEvent(event);
    } catch (_) {
      return _encodingFailure();
    }
  }

  /// 错误事件只保存异常类型及堆栈位置，不记录可能包含秘密的异常原文。
  Future<MSXLogWriteResult> setDartAndFlutterErrorEvent(Object error, StackTrace stack) {
    return recordImportantEvent('dart_flutter_error', data: {
      'error_type': error.runtimeType.toString(),
      'stack': stack.toString(),
    });
  }

  /// 普通事件默认异步提交，但返回值只有 persisted 才代表已落盘。
  /// 调用方 await 后可明确处理失败；未 await 的调用也会通过 onWriteFailure 被报告。
  Future<MSXLogWriteResult> recordEvent(Map<String, dynamic> event, {bool important = false}) {
    if (isMemoryOnly) {
      _syncMemoryLogAccount();
      final MSXBufferedLog record;
      try {
        final rawTime = event['timestamp'];
        final time = rawTime is String ? DateTime.tryParse(rawTime) : null;
        record = MSXBufferedLog(event, time?.toLocal() ?? DateTime.now());
      } catch (_) {
        return _encodingFailure();
      }
      final size = record.bytes.length;
      if (size > _memoryLogByteLimit) {
        return Future.value(const MSXLogWriteResult(
          MSXLogWriteStatus.failed,
          failure: MSXLogFailure.tooLarge,
        ));
      }
      while (_memoryLogs.length >= _memoryLogLimit ||
          _memoryLogBytes + size > _memoryLogByteLimit) {
        _memoryLogBytes -= _memoryLogs.removeFirst().bytes.length;
      }
      _memoryLogs.addLast(record);
      _memoryLogBytes += size;
      return Future.value(MSXLogWriteResult(
        MSXLogWriteStatus.memoryOnly,
        eventId: record.id,
      ));
    }
    return _recorder.record(event, important: important);
  }

  /// 重要操作在容量拥塞时最多等待 5 秒；失败返回明确结果，不抛异常伪装成业务失败。
  /// 存储故障时有限缓冲只属于 bufferedForRetry，绝不承诺进程退出后仍可恢复。
  Future<MSXLogWriteResult> recordImportantEvent(String name, {Map<String, dynamic>? data}) {
    return recordEvent({'event_type': 'important_operation', 'event_name': name,
      'timestamp': DateTime.now().toIso8601String(), 'event_data': data}, important: true);
  }

  Future<MSXLogWriteResult> _encodingFailure() {
    const result = MSXLogWriteResult(MSXLogWriteStatus.failed, failure: MSXLogFailure.encoding);
    _reportWriteFailure(result);
    return Future.value(result);
  }

  void _reportWriteFailure(MSXLogWriteResult result) {
    lastWriteFailure = result;
    _writeFailures++;
    if (_writeFailures == 1 || _writeFailures % 100 == 0) {
      logger.w('行为日志未持久化：${result.failure?.name}，累计 $_writeFailures 次');
    }
    try {
      onWriteFailure?.call(result);
    } catch (error) {
      logger.w('行为日志失败观察者异常：${error.runtimeType}');
    }
  }

  Future<void> _flushBufferToFile2() {
    if (isMemoryOnly) return Future<void>.value();
    if (_flushFuture != null) return _flushFuture!;
    return _flushFuture = _archivePendingLogs().whenComplete(() { _flushFuture = null; });
  }

  /// SQLite 接收成功后异步归档。批次路径已在 DB 中提交，写文件后才事务确认删除，
  /// 在任何步骤退出都可以重放同名批次，避免旧方案“文件已写、确认前退出”造成重复。
  Future<void> _archivePendingLogs() async {
    await _recorder.retry();
    await _archiveLock.synchronized(() async {
      try {
        final queue = await _fileLock.synchronized(_ensureQueue);
        final root = await _ensureLogRootDirectory();
        final store = MSXLogFileStore(writer: _atomicWriter, onMaintenanceError: (error) {
          logger.w('行为日志磁盘预算压力：${error.runtimeType}');
        });
        await _measureLog('archive', () async {
          while (true) {
            final batch = await queue.claim(_buildBaseInfoEntry());
            if (batch == null) break;
            final file = File(p.join(root.path, batch.path));
            final previous = await file.exists() ? await file.length() : 0;
            final bytes = batch.encode();
            await store.writeBatch(file, bytes);
            if (_archiveBytes != null) {
              _archiveBytes = _archiveBytes! + bytes.length - previous;
            }
            await _beforeArchiveAcknowledge?.call(batch.id);
            await queue.acknowledge(batch.id);
          }
        });
        // 复用扫描结果并累计新归档字节；新增压力不受五分钟维护间隔限制。
        final now = _maintenanceNow();
        final diskBytes = await queue.diskBytes;
        final due = _lastMaintenanceAt == null ||
            now.isBefore(_lastMaintenanceAt!) ||
            now.difference(_lastMaintenanceAt!) >= const Duration(minutes: 5);
        // 队列自身超限且无可淘汰文件时，不因同一份压力每轮扫描/整理。
        // 分开比较归档和队列：新归档可淘汰，即使数据库缩小也应立即维护。
        final pressureIncreased = _archiveBytes != null &&
            _archiveBytes! + diskBytes > _maxLogSizeBytes &&
            (_archiveBytes! > _archiveBytesAtMaintenance ||
                diskBytes > _queueBytesAtMaintenance);
        if (due || _archiveBytes == null || pressureIncreased) {
          await _measureLog('maintenance', () async {
            await _beforeMaintenance?.call();
            await queue.compact();
            final queueBytes = await queue.diskBytes;
            _archiveBytes = await store.maintain(root: root, maxDiskBytes: _maxLogSizeBytes.floor(),
              queueDiskBytes: queueBytes, protectedPaths: await queue.protectedPaths(), now: now);
            _archiveBytesAtMaintenance = _archiveBytes!;
            _queueBytesAtMaintenance = queueBytes;
            _lastMaintenanceAt = now;
          });
        }
        lastArchiveErrorType = null;
      } catch (error) {
        // 归档失败不撤销已提交的持久化收据，也不删除队列，下一次定时任务继续恢复。
        lastArchiveErrorType = error.runtimeType.toString();
        logger.w('行为日志归档未完成，队列保留：${error.runtimeType}');
      }
    });
  }

  DateTime _extractTimestamp(Map<String, dynamic> event) {
    final dynamic raw = event['timestamp'];
    if (raw is String) {
      try {
        return DateTime.parse(raw).toLocal();
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  int _compareLogTimestamp(
    Map<String, dynamic> first,
    Map<String, dynamic> second,
  ) {
    final firstTs = _extractTimestamp(first);
    final secondTs = _extractTimestamp(second);
    return firstTs.compareTo(secondTs);
  }

  Future<bool> _isDirectoryEmpty(Directory directory) async {
    if (!await directory.exists()) {
      return true;
    }

    try {
      return await directory.list(followLinks: false).isEmpty;
    } catch (_) {
      return true;
    }
  }

  /// 调试用：查看当前日志按目录与文件的存储结构
  Future<Map<String, List<String>>> debugInspectLogStorage({
    bool includeDirectories = true,
    bool includeFiles = true,
  }) async {
    await _flushBufferToFile2();

    final rootDir = await _ensureLogRootDirectory();
    if (await _isDirectoryEmpty(rootDir)) {
      return {
        'directories': <String>[],
        'files': <String>[],
      };
    }

    final directories = <String>[];
    final files = <String>[];

    await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
      final relativePath = p.relative(entity.path, from: rootDir.path);
      if (relativePath.isEmpty) continue;

      if (includeDirectories && entity is Directory) {
        directories.add(relativePath);
      } else if (includeFiles && entity is File) {
        files.add(relativePath);
      }
    }

    directories.sort();
    files.sort();

    return {
      'directories': directories,
      'files': files,
    };
  }

  /// 调试用：生成日志压缩包并返回 zip 文件
  Future<File?> debugCreateLogArchive({
    bool overwriteExisting = true,
  }) async {
    final file = await _createLogArchiveFile(overwriteExisting: overwriteExisting);
    return file;
  }

  String? _archiveKeyOverride;

  @visibleForTesting
  void setArchiveKeyForTest(String? keyHex) {
    _archiveKeyOverride = keyHex;
  }

  Future<File?> _createLogArchiveFile({bool overwriteExisting = true}) async {
    if (isMemoryOnly) {
      throw StateError('Diagnostic log archives are disabled for this build');
    }
    await flushLogs();
    return _withLogFiles(() async {
      final rootDir = await _ensureLogRootDirectory();

      // 队列未完成时不能导出一个看似成功但缺少已接收日志的压缩包。
      final pending = await (await _ensureQueue()).pendingCount;
      if (pending > 0 || _recorder.bufferedCount > 0) {
        throw StateError('Log archive is incomplete');
      }

      if (await _isDirectoryEmpty(rootDir)) {
        return null;
      }

      final key = _readArchiveKey();
      final now = DateTime.now();
      // 使用精确到秒的时间戳作为文件名，防止重复
      final fileName = 'user_behavior_logs_${now.year.toString().padLeft(4, '0')}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}'
          '${now.second.toString().padLeft(2, '0')}.zip';

      final tempDir = await _getTemporaryDirectory();
      final zipFile = File(p.join(tempDir.path, fileName));

      // 清理历史压缩包，避免累积占用空间
      await _cleanupExistingArchives(tempDir, prefix: 'user_behavior_logs_');

      if (await zipFile.exists()) {
        if (overwriteExisting) {
          await zipFile.delete();
        } else {
          return zipFile;
        }
      }

      try {
        if (_zipDirectoryDelegate != null) {
          await _zipDirectoryDelegate!(sourceDir: rootDir, zipFile: zipFile);
        } else {
          await ZipFile.createFromDirectory(
            sourceDir: rootDir,
            zipFile: zipFile,
            recurseSubDirs: true,
          );
        }
        return await _encryptArchiveFile(zipFile, key);
      } finally {
        if (await zipFile.exists()) {
          await zipFile.delete();
        }
      }
    });
  }

  Future<void> _cleanupExistingArchives(
    Directory tempDir, {
    required String prefix,
  }) async {
    try {
      await for (final entity in tempDir.list(followLinks: false)) {
        if (entity is! File) continue;

        final name = p.basename(entity.path);
        final lower = name.toLowerCase();
        final isZip = lower.endsWith('.zip');
        final isEnc = lower.endsWith('.zip.enc') || lower.endsWith('.enc');

        if (name.startsWith(prefix) && (isZip || isEnc)) {
          await entity.delete().catchError((error) {
            return entity;
          });
        }
      }
    } catch (error) {}
  }

  Future<File> _encryptArchiveFile(File zipFile, Uint8List key) async {
    final iv = _generateRandomBytes(12);

    final plainBytes = await zipFile.readAsBytes();

    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)),
      );

    // cipher.process() 在 GCM 模式下已经返回 密文+tag
    final cipherTextWithTag = cipher.process(plainBytes);

    // 组合格式：[IV] + [密文+tag]
    final payload = BytesBuilder()
      ..add(iv)
      ..add(cipherTextWithTag);

    final encryptedFile = File('${zipFile.path}.enc');
    await encryptedFile.writeAsBytes(payload.toBytes(), flush: true);

    return encryptedFile;
  }

  String get _archiveKeyHex =>
      _archiveKeyOverride ??
      const String.fromEnvironment('USER_BEHAVIOR_LOG_AES_KEY');

  static final _archiveKeyPattern = RegExp(r'^[0-9a-fA-F]{64}$');

  static bool _isValidArchiveKey(String value) =>
      value.length == 64 && _archiveKeyPattern.hasMatch(value);

  Uint8List _readArchiveKey() {
    final hex = _archiveKeyHex;
    if (!_isValidArchiveKey(hex)) {
      throw StateError('Diagnostic archive encryption key is missing or invalid');
    }

    return Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }

  Uint8List _generateRandomBytes(int length) {
    final secureRandom = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = secureRandom.nextInt(256);
    }
    return bytes;
  }

  /// 获取所有日志数据
  Future<List<Map<String, dynamic>>> getAllLogs(BuildContext context) async {
    if (isMemoryOnly) {
      _syncMemoryLogAccount();
      return [
        for (final record in _memoryLogs)
          jsonDecode(utf8.decode(record.bytes)) as Map<String, dynamic>,
      ]..sort(_compareLogTimestamp);
    }
    await _flushBufferToFile2();

    try {
      final rootDir = await _ensureLogRootDirectory();

      final List<Map<String, dynamic>> logs = [];
      await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
        if (entity is! File || !entity.path.endsWith('.json')) {
          continue;
        }

        try {
          final content = await entity.readAsString();
          if (content.trim().isEmpty) continue;

          final decoded = jsonDecode(content);
          if (decoded is List) {
            for (final item in decoded) {
              if (item is Map<String, dynamic>) {
                logs.add(item);
              } else if (item is Map) {
                logs.add(item.map((key, value) => MapEntry('$key', value)));
              }
            }
          }
        } catch (error) {
          logger.w('行为日志文件读取失败：${error.runtimeType}');
        }
      }

      final pending = await _fileLock.synchronized(() async => (await _ensureQueue()).readPending());
      final seen = logs.map((entry) => entry['_log_id']).whereType<String>().toSet();
      for (final record in pending) {
        if (seen.add(record.id)) {
          logs.add(jsonDecode(utf8.decode(record.bytes)) as Map<String, dynamic>);
        }
      }
      logs.sort(_compareLogTimestamp);
      return logs;
    } catch (e) {
      logger.w('行为日志汇总失败：${e.runtimeType}');
      return [];
    }
  }

  /// 生成日志压缩包，返回生成的 zip 文件（保存在临时目录）。
  Future<File?> uploadLogsToServer({
    required BuildContext context,
  }) async {
    try {
      MSXLoading.show();
      // 仅生成压缩包文件，交由调用方决定后续处理方式
      return await _createLogArchiveFile();
    } catch (e) {
      return null;
    } finally {
      MSXLoading.dismiss();
    }
  }

  /// 上传加密诊断归档。uid 仅用于检索，未登录时使用匿名标记。
  /// 后台明确要求所有 App 环境及包型统一上传到下方唯一地址；域名中的 qa
  /// 不表示按 App 环境切换服务，不得接入业务环境地址选择或线路切换。
  /// 该接口按后台契约不鉴权，不携带 Token、Cookie 或公共请求层拦截器；
  /// uid 不是身份凭证，不可据此认定上传者身份。上传仍须由设置页经用户确认触发。
  Future<void> uploadLogArchive({
    String? uid,
    dio.ProgressCallback? onSendProgress,
    void Function(bool success, File? archiveFile)? onCompleted,
    dio.HttpClientAdapter? httpClientAdapter,
  }) async {
    File? uploadedFile;
    dio.Dio? client;
    try {
      final archiveFile = await _createLogArchiveFile(overwriteExisting: true);
      if (archiveFile != null && await archiveFile.exists()) {
        final resolvedFileName = p.basename(archiveFile.path);
        final resolvedUid = uid?.trim() ?? '';
        // 独立客户端不加载登录凭证、Cookie 或业务请求拦截器。
        client = dio.Dio(dio.BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 45),
          receiveTimeout: const Duration(seconds: 45),
          followRedirects: false,
        ));
        if (httpClientAdapter != null) {
          client.httpClientAdapter = httpClientAdapter;
        }
        final formData = dio.FormData.fromMap({
          'uid': resolvedUid.isEmpty ? 'anonymous' : resolvedUid,
          'filename': resolvedFileName,
          'file': await dio.MultipartFile.fromFile(
            archiveFile.path,
            filename: resolvedFileName,
            contentType: dio.DioMediaType('application', 'octet-stream'),
          ),
        });
        final response = await client.post<dynamic>(
          'https://mngt-qa.msxzcun.click/api/ex/upload',
          data: formData,
          onSendProgress: onSendProgress,
        );
        final status = response.statusCode;
        if (status != null && status >= 200 && status < 300) {
          uploadedFile = archiveFile;
        }
      }
    } catch (error) {
      logger.w('行为日志归档上传失败：${error.runtimeType}');
    } finally {
      client?.close();
    }
    onCompleted?.call(uploadedFile != null, uploadedFile);
  }

  Future<bool> exportLogsToFile({
    required BuildContext context,
  }) async {
    try {
      MSXLoading.show();
      final archiveFile = await _createLogArchiveFile(overwriteExisting: true);
      if (archiveFile == null) {
        // 没有日志可导出时视为成功
        return true;
      }
      bool result = false;
      if (Platform.isAndroid) {
        result = await MSXWriteFileUtils.writeLogToDownloadFolder2(
          sourceFile: archiveFile,
        );
      } else if (Platform.isIOS) {
        result = await MSXWriteFileUtils.writeIosFile(sourceFile: archiveFile);
      } else {
        result = await archiveFile.exists();
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
      }
      return false;
    } finally {
      MSXLoading.dismiss();
    }
  }

  /// 清空所有日志
  Future<void> clearLogs() async {
    _clearMemoryLogs();
    if (isMemoryOnly) return;
    await _recorder.beginClear();
    try {
      await _flushFuture;
      await _withLogFiles(() async {
        final queue = await _ensureQueue();
        await queue.clear();
        final root = await _ensureLogRootDirectory();
        if (await root.exists()) await root.delete(recursive: true);
        await root.create(recursive: true);
        _lastMaintenanceAt = null;
        _archiveBytes = null;
      });
    } finally {
      _recorder.resume();
    }
  }

  Future<void> dispose() async {
    _clearMemoryLogs();
    _flushTimer?.cancel();
    _flushTimer = null;
    await _recorder.close();
    await _flushBufferToFile2();
    await _withLogFiles(() async {
      await _queue?.close();
      _queue = null;
    });
  }

}

// 路由跟踪器具
class MSX_AutoRouteObserver extends RouteObserver<PageRoute> {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _trackPageView(route, 'didPush');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _trackPageView(previousRoute, 'didPop');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) {
      _trackPageView(newRoute, 'didReplace');
    }
  }

  void _trackPageView(Route<dynamic>? route, String trigger) {
    if (route is MaterialPageRoute) {
      MSXUserBehaviorTracker().trackPageView(
        route.builder.runtimeType.toString(),
        extraData: {
          'trigger': trigger,
        },
      );
    } else if (route is PageRoute) {
      MSXUserBehaviorTracker().trackPageView(
        route.settings.name ?? route.runtimeType.toString(),
        extraData: {
          'trigger': trigger,
          "device_name": MSXAppInfoManager().appInfo?.deviceName,
          "os": MSXAppInfoManager().appInfo?.os,
          "version_name": MSXAppInfoManager().appInfo?.versionName,
        },
      );
    } else if (route is DialogRoute) {
      MSXUserBehaviorTracker().trackPageView(
        route.settings.name ?? route.runtimeType.toString(),
        isDialog: true,
        extraData: {
          'trigger': trigger,
        },
      );
    }
  }
}

class MSX_HourlyLogPartition {
  final int year;
  final int month;
  final int day;
  final int hour;

  const MSX_HourlyLogPartition({
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
  });

  factory MSX_HourlyLogPartition.fromDateTime(DateTime dateTime) {
    return MSX_HourlyLogPartition(
      year: dateTime.year,
      month: dateTime.month,
      day: dateTime.day,
      hour: dateTime.hour,
    );
  }

  String get yearSegment => year.toString().padLeft(4, '0');

  String get monthSegment => month.toString().padLeft(2, '0');

  String get daySegment => day.toString().padLeft(2, '0');

  String get hourSegment => hour.toString().padLeft(2, '0');

  /// 形如 2025_11_06，用作当天目录名
  String get directoryName => '${yearSegment}_${monthSegment}_$daySegment';

  /// 形如 14.json，用作小时级日志文件名
  String get fileName => '$hourSegment.json';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSX_HourlyLogPartition &&
        other.year == year &&
        other.month == month &&
        other.day == day &&
        other.hour == hour;
  }

  @override
  int get hashCode => Object.hash(year, month, day, hour);
}
