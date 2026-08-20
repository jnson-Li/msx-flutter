import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart';
import 'package:flutter_archive/flutter_archive.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_tracker/msx_write_txt.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';
import 'package:synchronized/synchronized.dart';

import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

const String Request_Api_Post = 'post';
const String Request_Api_Get = 'get';
const String Request_Api_Delete = 'delete';
const String Socket_Behavior_Event = 'socket_behavior_event';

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

  // 内存缓冲区，用于批量写入日志，避免频繁 IO
  final List<Map<String, dynamic>> _logBuffer = [];

  // 缓冲区写盘阈值，达到后触发一次落盘
  final int _bufferSize = 20;
  Timer? _flushTimer;

  // 最大日志大小（默认20M）
  num _maxLogSizeBytes = 40 * 1024 * 1024;

  num get maxLogSize => _maxLogSizeBytes;

  set maxLogSize(num megabytes) {
    if (megabytes <= 0) throw ArgumentError('Size error');
    _maxLogSizeBytes = megabytes * 1024 * 1024;
  }

  // 路由观察器（用于自动页面追踪）
  final MSX_AutoRouteObserver _routeObserver = MSX_AutoRouteObserver();

  /// 获取路由观察器实例
  RouteObserver<PageRoute> get routeObserver => _routeObserver;

  // 文件写入互斥锁，确保跨线程/异步场景下写盘的原子性
  final _fileLock = Lock();

  // 临时目录提供者（用于依赖注入，方便测试）
  Future<Directory> Function()? _tempDirectoryProvider;

  // 应用文档目录提供者（用于测试环境重定向目录）
  Future<Directory> Function()? _applicationDocumentsDirectoryProvider;

  // 目录压缩委托（用于测试环境绕过原生插件）
  Future<void> Function({required Directory sourceDir, required File zipFile})?
      _zipDirectoryDelegate;

  // 供调试/自测时重定向日志根目录到指定路径
  Future<void> debugOverrideLogRootDirectory(Directory? directory) async {
    await _fileLock.synchronized(() async {
      _logRootDir = directory;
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
    try {
      if (_logRootDir != null && await _logRootDir!.exists()) {
        return _logRootDir!;
      }

      final directory = _applicationDocumentsDirectoryProvider != null
          ? await _applicationDocumentsDirectoryProvider!()
          : await getApplicationDocumentsDirectory();
      final targetDir = Directory(p.join(directory.path, _logRootDirectoryName));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
      _logRootDir = targetDir;
      return targetDir;
    } catch (error) {
      if (kDebugMode) {
      }
      final tempDir = await _getTemporaryDirectory();
      final fallback = Directory(p.join(tempDir.path, _logRootDirectoryName));
      if (!await fallback.exists()) {
        await fallback.create(recursive: true);
      }
      _logRootDir = fallback;
      return fallback;
    }
  }

  /// 初始化追踪器
  Future<void> initialize() async {
    await _ensureLogRootDirectory();

    // 设置定时刷新缓冲区（防止崩溃的没有记录，可以把30s 改成更短时间）
    _flushTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_logBuffer.isNotEmpty) {
        _flushBufferToFile2();
      }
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

  List<dynamic> _ensureBaseInfoEntry(List<dynamic> logs) {
    try {
      final baseEntry = _buildBaseInfoEntry();
      final index = logs.indexWhere((element) {
        return element is Map<String, dynamic> && element['entry_type'] == 'base_info';
      });

      if (index == -1) {
        return [baseEntry, ...logs];
      }

      final List<dynamic> copy = List<dynamic>.from(logs);
      copy.removeAt(index);
      copy.insert(0, baseEntry);
      return copy;
    } catch (error, stackTrace) {
      if (kDebugMode) {
      }
      return logs;
    }
  }

  /// 记录普通事件
  void trackNormalEvent(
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
      _addToBuffer(event);
    } catch (e) {}
  }

  /// 记录页面浏览事件的
  void trackPageView(String pageName, {bool isDialog = false, Map<String, dynamic>? extraData}) {
    try {
      final event = {
        'event_type': 'page_view',
        'page_name': pageName,
        'isDialog': isDialog,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      _addToBuffer(event);
    } catch (e) {}
  }

  /// 记录API请求事件的
  void trackApiRequest(
    String apiPath, {
    required String method,
    int? statusCode,
    dynamic header,
    dynamic requestData,
    dynamic responseData,
    Map<String, dynamic>? extraData,
  }) {
    try {
      final Map<String, dynamic> mergedExtraData = {
        if (extraData != null) ...extraData,
        if (requestData != null) '请求数据': requestData,
        if (responseData != null) '响应数据': responseData,
      };
      final event = {
        'event_type': 'api_request',
        'api_path': apiPath,
        'method': method,
        'status_code': statusCode,
        "requestData": requestData,
        "responseData": responseData,
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': mergedExtraData.isEmpty ? null : mergedExtraData,
      };
      _addToBuffer(event);
    } catch (e) {}
  }

  /// 记录http error的
  void trackApiRequestError(
    String apiPath, {
    required String method,
    dynamic header,
    dynamic error,
    dynamic requestData,
  }) {
    try {
      final event = {
        'event_type': 'api_request_error',
        'api_path': apiPath,
        'method': method,
        "requestData": requestData,
        'timestamp': DateTime.now().toIso8601String(),
        'error_data': error
      };
      _addToBuffer(event);
    } catch (e) {}
  }

  /// 记录按钮点击事件
  void trackButtonClick(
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
      _addToBuffer(event);
    } catch (e) {}
  }

  /// 记录用户合约webSocket事件，持仓，委托，资产等
  void trackUserWebScoketEvent({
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
      _addToBuffer(event);
    } catch (e) {}
  }

  void trackWebSocketInfo({
    String? socketType,
    Map<String, dynamic>? extraData,
  }) {
    try {
      final event = {
        'event_type': 'WS信息',
        'timestamp': DateTime.now().toIso8601String(),
        'extra_data': extraData,
      };
      _addToBuffer(event);
    } catch (e) {}
  }

  /// 记录自定义事件
  void trackCustomEvent(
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
      _addToBuffer(event);
    } catch (e) {}
  }

  ///dart 或者flutter error
  void setDartAndFlutterErrorEvent(
    Object error,
    StackTrace stack,
  ) {
    try {
      // ignore: unused_local_variable
      final event = {
        "dart_flutter_error": error.toString(),
        "stackTrace_error": stack.toString(),
        "device_name": MSXAppInfoManager().appInfo?.deviceName,
        "os": MSXAppInfoManager().appInfo?.os,
        "version_name": MSXAppInfoManager().appInfo?.versionName,
      };
      // _addToBuffer(event);
    } catch (e) {}
  }

  /// 添加事件到缓冲区
  void _addToBuffer(Map<String, dynamic> event) {
    if (kDebugMode) {
    }

    _logBuffer.add(event);

    if (_logBuffer.length >= _bufferSize) {
      _flushBufferToFile2();
    }
  }

  Future<void> _flushBufferToFile2() async {
    if (_logBuffer.isEmpty) return;

    await _fileLock.synchronized(() async {
      if (_logBuffer.isEmpty) return;

      try {
        // 复制一份缓冲区数据，避免后续写入影响排序
        final logsToPersist = _logBuffer.map((event) => Map<String, dynamic>.from(event)).toList();
        final rootDir = await _ensureLogRootDirectory();

        // 根据时间戳按“天-小时”归组，便于拆分不同文件
        final Map<MSX_HourlyLogPartition, List<Map<String, dynamic>>> grouped = {};
        for (final event in logsToPersist) {
          final timestamp = _normalizeToHour(_extractTimestamp(event));
          final partition = MSX_HourlyLogPartition.fromDateTime(timestamp);
          grouped.putIfAbsent(partition, () => <Map<String, dynamic>>[]).add(event);
        }

        // 将每组数据落盘
        for (final entry in grouped.entries) {
          await _persistLogsForPartition(rootDir, entry.key, entry.value);
        }

        _logBuffer.clear();
      } catch (e) {
        // 紧急恢复：尝试直接保存当前 buffer
        try {
          // 如果结构化目录写入失败，退化为写入恢复文件，尽量保留数据
          final rootDir = await _ensureLogRootDirectory();
          final fallbackFile = File(p.join(rootDir.path, 'fallback_recover.json'));
          await fallbackFile.writeAsString(
            jsonEncode(_logBuffer),
            mode: FileMode.writeOnly,
            flush: true,
          );
          _logBuffer.clear();
        } catch (e) {}
      }
    });
  }

  /// 修剪日志到最大允许大小
  List<dynamic> _trimLogsToMaxSize(List<dynamic> logs) {
    try {
      Map<String, dynamic>? baseEntry;
      final List<dynamic> others = [];

      for (final item in logs) {
        if (item is Map<String, dynamic> && item['entry_type'] == 'base_info') {
          baseEntry ??= item;
          continue;
        }
        others.add(item);
      }

      List<dynamic> rebuild(List<dynamic> payload) {
        if (baseEntry != null) {
          return [baseEntry, ...payload];
        }
        return payload;
      }

      List<dynamic> candidate = rebuild(others);
      int currentSize = utf8.encode(jsonEncode(candidate)).length;
      if (currentSize <= _maxLogSizeBytes) return candidate;

      final trimmed = List<dynamic>.from(others);
      while (trimmed.isNotEmpty) {
        trimmed.removeAt(0);
        candidate = rebuild(trimmed);
        currentSize = utf8.encode(jsonEncode(candidate)).length;
        if (currentSize <= _maxLogSizeBytes) {
          break;
        }
      }

      return candidate;
    } catch (error, stackTrace) {
      if (kDebugMode) {
      }
      return logs;
    }
  }

  Future<void> _persistLogsForPartition(
    Directory rootDir,
    MSX_HourlyLogPartition partition,
    List<Map<String, dynamic>> events,
  ) async {
    try {
      final dayDirectory = Directory(
        p.join(
          rootDir.path,
          partition.directoryName,
        ),
      );

      if (!await dayDirectory.exists()) {
        await dayDirectory.create(recursive: true);
      }

      final file = File(p.join(dayDirectory.path, partition.fileName));

      List<dynamic> existingLogs = [];
      if (!await file.exists()) {
        final initial = [_buildBaseInfoEntry()];
        await file.writeAsString(jsonEncode(initial), flush: true);
        existingLogs = initial;
      }

      if (existingLogs.isEmpty) {
        try {
          final content = await file.readAsString();
          existingLogs =
              content.trim().isEmpty ? <dynamic>[] : jsonDecode(content) as List<dynamic>;
        } catch (e) {
          if (kDebugMode) {
          }
          existingLogs = <dynamic>[];
        }
      }

      existingLogs = _ensureBaseInfoEntry(existingLogs);

      existingLogs.addAll(
        events.map((event) => Map<String, dynamic>.from(event)).toList(),
      );

      final trimmedLogs = _trimLogsToMaxSize(existingLogs);
      await file.writeAsString(
        jsonEncode(trimmedLogs),
        mode: FileMode.writeOnly,
        flush: true,
      );
    } catch (error) {}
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

  DateTime _normalizeToHour(DateTime timestamp) {
    return DateTime(timestamp.year, timestamp.month, timestamp.day, timestamp.hour);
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

  Future<File?> _createLogArchiveFile({bool overwriteExisting = true}) async {
    await _flushBufferToFile2();
    final rootDir = await _ensureLogRootDirectory();

    // 清理超过7天的旧日志
    await _cleanupOldLogs(rootDir, retentionDays: 7);

    if (await _isDirectoryEmpty(rootDir)) {
      return null;
    }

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

    // 借助 flutter_archive 将目录打包成 zip
    if (_zipDirectoryDelegate != null) {
      await _zipDirectoryDelegate!(sourceDir: rootDir, zipFile: zipFile);
    } else {
      await ZipFile.createFromDirectory(
        sourceDir: rootDir,
        zipFile: zipFile,
        recurseSubDirs: true,
      );
    }

    final encrypted = await _encryptArchiveFile(zipFile);
    return encrypted;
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

  /// 清理超过指定天数的旧日志
  ///
  /// - [rootDir]: 日志根目录
  /// - [retentionDays]: 保留天数，默认7天
  Future<void> _cleanupOldLogs(
    Directory rootDir, {
    int retentionDays = 7,
  }) async {
    try {
      final now = DateTime.now();
      final cutoffDate =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: retentionDays));
      int deletedDirs = 0;
      int deletedFiles = 0;

      await for (final entity in rootDir.list(followLinks: false)) {
        if (entity is Directory) {
          final dirName = p.basename(entity.path);

          // 解析目录名：2025_11_06 格式
          final dirDate = _parseDirNameToDate(dirName);
          if (dirDate != null && dirDate.isBefore(cutoffDate)) {
            try {
              await entity.delete(recursive: true);
              deletedDirs++;
            } catch (e) {}
          }
        } else if (entity is File) {
          // 清理根目录下我们产生的临时恢复文件
          final fileName = p.basename(entity.path);
          // 只清理我们自己创建的 fallback_recover.json
          if (fileName == 'fallback_recover.json') {
            try {
              final stat = await entity.stat();
              final fileDate = DateTime(
                stat.modified.year,
                stat.modified.month,
                stat.modified.day,
              );

              if (fileDate.isBefore(cutoffDate)) {
                await entity.delete();
                deletedFiles++;
              }
            } catch (e) {}
          }
        }
      }
    } catch (error) {}
  }

  /// 解析目录名为日期（格式：2025_11_06）
  DateTime? _parseDirNameToDate(String dirName) {
    try {
      // 匹配格式：YYYY_MM_DD
      final pattern = RegExp(r'^(\d{4})_(\d{2})_(\d{2})$');
      final match = pattern.firstMatch(dirName);

      if (match != null) {
        final year = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final day = int.parse(match.group(3)!);
        return DateTime(year, month, day);
      }
    } catch (e) {}
    return null;
  }

  /// 使用 AES-256-GCM 对生成的压缩包进行加密，并返回 `.enc` 文件。
  ///
  /// - 密钥来源：对文件名执行 SHA-256，得到 32 字节对称密钥。
  /// - 输出格式：`[12字节随机IV] + [密文] + [16字节认证标签]`。
  /// - 加密成功后会删除明文 zip，仅保留 `.enc` 文件。
  Future<File> _encryptArchiveFile(File zipFile) async {
    final key = _deriveEncryptionKey();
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

    if (await zipFile.exists()) {
      await zipFile.delete();
    }

    return encryptedFile;
  }

  Uint8List _deriveEncryptionKey() {
    const passphrase = 'juApp2025';
    final bytes = utf8.encode(passphrase);
    if (bytes.length == 32) {
      return Uint8List.fromList(bytes);
    }

    final buffer = Uint8List(32);
    for (var i = 0; i < buffer.length; i++) {
      buffer[i] = bytes[i % bytes.length];
    }
    return buffer;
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
    await _flushBufferToFile2();

    try {
      final rootDir = await _ensureLogRootDirectory();
      if (await _isDirectoryEmpty(rootDir)) {
        return [];
      }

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
        } catch (error) {}
      }

      logs.sort(_compareLogTimestamp);
      return logs;
    } catch (e) {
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

  /// 日志压缩包上传预留逻辑，后续接入后台接口时补充
  Future<void> uploadLogArchive({
    required String uid,
    dio.ProgressCallback? onSendProgress,
    void Function(bool success, File? archiveFile)? onCompleted,
  }) async {
    final archiveFile = await _createLogArchiveFile(overwriteExisting: true);
    if (archiveFile == null || !await archiveFile.exists()) {
      if (kDebugMode) {
      }
      onCompleted?.call(false, null);
      return;
    }

    final resolvedFileName = p.basename(archiveFile.path);
    final client = MSXRequest().createStandaloneDio();
    client.options = client.options.copyWith(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 45),
      headers: {
        ...client.options.headers,
      },
    );

    try {
      final formData = dio.FormData.fromMap({
        'file': await dio.MultipartFile.fromFile(
          archiveFile.path,
          filename: resolvedFileName,
        ),
        'uid': uid,
        'filename': resolvedFileName,
      });

      final response = await client.post<dynamic>(
        'https://file-prod.judata.online/api/ex/upload',
        data: formData,
        options: dio.Options(contentType: 'multipart/form-data'),
        onSendProgress: onSendProgress,
      );

      final success = response.statusCode == 200;
      onCompleted?.call(success, success ? archiveFile : null);
    } catch (error) {
      onCompleted?.call(false, null);
    }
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
    _logBuffer.clear();
    final rootDir = await _ensureLogRootDirectory();
    if (await rootDir.exists()) {
      await rootDir.delete(recursive: true);
    }
    _logRootDir = null;
    await _ensureLogRootDirectory();
  }

  /// 销毁追踪器
  Future<void> dispose() async {
    _flushTimer?.cancel();
    await _flushBufferToFile2();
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
