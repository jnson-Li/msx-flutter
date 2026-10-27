import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart';

final File _testScriptFile = File.fromUri(Platform.script);
final Directory _testScriptDir = _testScriptFile.parent;
final Directory _baseTestFilesDir =
    Directory(p.join(_testScriptDir.path, 'testFiles'));
final RegExp _illegalPathCharacters = RegExp(r'[<>:"/\\|?*]');

String _directoryNameForTest(String testName) {
  final trimmed = testName.trim();
  if (trimmed.isEmpty) {
    return 'unnamed_test';
  }
  return trimmed.replaceAll(_illegalPathCharacters, '_');
}

Future<Directory> _prepareCaseDirectory(String testName) async {
  if (!await _baseTestFilesDir.exists()) {
    await _baseTestFilesDir.create(recursive: true);
  }
  final dirName = _directoryNameForTest(testName);
  final directory = Directory(p.join(_baseTestFilesDir.path, dirName));
  if (!await directory.exists()) {
    await directory.create(recursive: true);
  }
  return directory;
}

void main() {
  // 初始化 Flutter 测试环境（必须在所有测试之前）
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  MSXUserBehaviorTracker().setLogDatabaseFactory(databaseFactoryFfi);

  group('UserBehaviorTracker 测试', () {
    late MSXUserBehaviorTracker tracker;
    late Directory testFilesDir;
    late Directory testRunDir;
    late Directory logRootDir;

    setUp(() async {
      // 每个测试前创建新的 tracker 实例和测试目录
      tracker = MSXUserBehaviorTracker();

      // 使用固定的测试目录：test/tracker/testFiles/
      testFilesDir = _baseTestFilesDir;
      if (!await testFilesDir.exists()) {
        await testFilesDir.create(recursive: true);
      }
    });

    tearDown(() async {
      // 每个测试后清理测试子目录
      await tracker.dispose();
      tracker.setTempDirectoryProvider(null);
      tracker.setApplicationDocumentsDirectoryProvider(null);
      tracker.setZipDirectoryDelegate(null);
      await tracker.debugOverrideLogRootDirectory(null);
    });

    Future<void> _initializeTrackerFor(String testName) async {
      testRunDir = await _prepareCaseDirectory(testName);

      tracker.setTempDirectoryProvider(() async => testRunDir);
      tracker.setApplicationDocumentsDirectoryProvider(
        () async => testRunDir,
      );
      tracker.setZipDirectoryDelegate(
        ({required Directory sourceDir, required File zipFile}) async {
          final entries = <String>[];
          await for (final entity
              in sourceDir.list(recursive: true, followLinks: false)) {
            if (entity is File) {
              entries.add(p.relative(entity.path, from: sourceDir.path));
            }
          }

          final manifest = {
            'generated_at': DateTime.now().toIso8601String(),
            'source': sourceDir.path,
            'files': entries,
          };

          if (!await zipFile.parent.exists()) {
            await zipFile.parent.create(recursive: true);
          }

          await zipFile.writeAsBytes(
            utf8.encode(jsonEncode(manifest)),
            flush: true,
          );
        },
      );

      await tracker.debugOverrideLogRootDirectory(null);
      await tracker.initialize();
      final currentDir = tracker.debugCurrentLogRootDirectory();
      expect(currentDir, isNotNull, reason: '日志根目录尚未初始化，请检查目录提供者配置');
      logRootDir = currentDir!;
    }

    test('初始化追踪器', () async {
      await _initializeTrackerFor('初始化追踪器');
      final currentDir = tracker.debugCurrentLogRootDirectory();
      expect(currentDir, isNotNull);
      expect(await currentDir!.exists(), isTrue);
    });

    test('记录单条页面浏览日志', () async {
      await _initializeTrackerFor('记录单条页面浏览日志');

      tracker.trackPageView('HomePage', extraData: {'source': 'test'});

      // 等待缓冲区刷新
      await Future.delayed(const Duration(milliseconds: 100));

      final inspection = await tracker.debugInspectLogStorage();
      expect(inspection['files']!.length, greaterThan(0));
    });

    test('线路配置请求诊断可持久化到用户日志', () async {
      await _initializeTrackerFor('线路配置请求诊断可持久化到用户日志');

      final result = await tracker.trackNormalEvent(
        'line_config_request',
        extraData: {
          'stage': 'response',
          'outcome': 'success',
          'status_code': 200,
          'elapsed_ms': 123,
          'line_count': 2,
        },
      );

      expect(result.isDurable, isTrue);
      final archive = await tracker.debugCreateLogArchive();
      expect(archive, isNotNull);
    });

    test('批量写入日志', () async {
      await _initializeTrackerFor('批量写入日志');

      // 写入 50 条日志
      for (int i = 0; i < 50; i++) {
        tracker.trackPageView('Page_$i', extraData: {'index': i});
        tracker.trackButtonClick('Button_$i', screenName: 'Screen_$i');
        tracker.trackCustomEvent('CustomEvent_$i', eventData: {'data': i});
      }

      // 等待缓冲区刷新
      await Future.delayed(const Duration(seconds: 2));

      final inspection = await tracker.debugInspectLogStorage();
      final files = inspection['files']!;

      print('生成的日志文件: $files');
      expect(files.length, greaterThan(0));

      // 验证日志文件内容
      for (final relativePath in files) {
        final file = File(p.join(logRootDir.path, relativePath));
        if (file.path.endsWith('.json')) {
          final content = await file.readAsString();
          final logs = jsonDecode(content) as List;
          expect(logs.length, greaterThan(0));
          print('文件 $relativePath 包含 ${logs.length} 条日志');
        }
      }
    });

    test('按小时分片存储日志', () async {
      await _initializeTrackerFor('按小时分片存储日志');

      // 写入足够多的日志触发分片
      for (int i = 0; i < 30; i++) {
        tracker.trackApiRequest(
          '/api/test/$i',
          method: Request_Api_Post,
          statusCode: 200,
          requestData: {'param': i},
        );
      }

      await Future.delayed(const Duration(seconds: 2));

      final inspection = await tracker.debugInspectLogStorage();
      final directories = inspection['directories']!;
      final files = inspection['files']!;

      print('生成的目录: $directories');
      print('生成的文件: $files');

      // 应该有日期目录（格式：2025_11_06）
      expect(directories.length, greaterThan(0));
      // 应该有小时文件（格式：14.json）
      expect(files.where((f) => f.endsWith('.json')).length, greaterThan(0));
    });

    test('压缩并加密日志', () async {
      await _initializeTrackerFor('压缩并加密日志');

      // 写入一些测试日志
      for (int i = 0; i < 20; i++) {
        tracker.trackPageView('TestPage_$i');
      }

      await Future.delayed(const Duration(seconds: 1));

      // 创建加密压缩包
      final encryptedFile = await tracker.debugCreateLogArchive();

      expect(encryptedFile, isNotNull);
      expect(await encryptedFile!.exists(), isTrue);
      expect(encryptedFile.path.endsWith('.enc'), isTrue);

      final fileSize = await encryptedFile.length();
      print('加密文件大小: ${(fileSize / 1024).toStringAsFixed(2)} KB');
      print('加密文件路径: ${encryptedFile.path}');

      expect(fileSize, greaterThan(0));
    });

    test('加密文件格式正确', () async {
      await _initializeTrackerFor('加密文件格式正确');

      for (int i = 0; i < 10; i++) {
        tracker.trackButtonClick('Button_$i');
      }

      await Future.delayed(const Duration(seconds: 1));

      final encryptedFile = await tracker.debugCreateLogArchive();
      expect(encryptedFile, isNotNull);

      final bytes = await encryptedFile!.readAsBytes();

      // 验证文件格式：[12字节IV] + [密文+tag]
      expect(bytes.length, greaterThan(12 + 16)); // 至少有 IV + tag
      print('加密数据长度: ${bytes.length} 字节');
    });

    test('解密加密文件', () async {
      await _initializeTrackerFor('解密加密文件');

      // 写入测试数据
      const testData = {'test': 'data', 'value': 123};
      tracker.trackCustomEvent('TestEvent', eventData: testData);

      await Future.delayed(const Duration(seconds: 1));

      // 生成加密文件
      final encryptedFile = await tracker.debugCreateLogArchive();
      expect(encryptedFile, isNotNull);

      // 解密
      final decryptedBytes = await _decryptFile(encryptedFile!);
      expect(decryptedBytes, isNotNull);

      // 保存为 zip 文件
      final zipFile = File('${encryptedFile.path}.decrypted.zip');
      await zipFile.writeAsBytes(decryptedBytes!);

      expect(await zipFile.exists(), isTrue);
      print('解密成功，zip 文件: ${zipFile.path}');

      // 清理
      await zipFile.delete();
    });

    test('清理超过7天的旧日志', () async {
      await _initializeTrackerFor('清理超过7天的旧日志');

      // 手动创建一些过期的目录
      final oldDate1 = DateTime.now().subtract(const Duration(days: 10));
      final oldDate2 = DateTime.now().subtract(const Duration(days: 8));
      final recentDate = DateTime.now().subtract(const Duration(days: 3));

      final oldDir1 = Directory(p.join(
        logRootDir.path,
        _formatDateForDir(oldDate1),
      ));
      final oldDir2 = Directory(p.join(
        logRootDir.path,
        _formatDateForDir(oldDate2),
      ));
      final recentDir = Directory(p.join(
        logRootDir.path,
        _formatDateForDir(recentDate),
      ));

      await oldDir1.create();
      await oldDir2.create();
      await recentDir.create();

      // 创建测试文件
      await File(p.join(oldDir1.path, '14.json')).writeAsString('[]');
      await File(p.join(oldDir2.path, '15.json')).writeAsString('[]');
      await File(p.join(recentDir.path, '16.json')).writeAsString('[]');

      print('创建的目录:');
      print('  - ${oldDir1.path} (10天前)');
      print('  - ${oldDir2.path} (8天前)');
      print('  - ${recentDir.path} (3天前)');

      // 触发清理（通过创建压缩包）
      final inspection1 = await tracker.debugInspectLogStorage();
      print('清理前目录数: ${inspection1["directories"]!.length}');

      // 写入一条日志触发压缩（会自动清理）
      tracker.trackPageView('TriggerCleanup');
      await Future.delayed(const Duration(milliseconds: 500));

      await tracker.debugCreateLogArchive();

      // 检查清理结果
      final inspection2 = await tracker.debugInspectLogStorage();
      print('清理后目录数: ${inspection2["directories"]!.length}');

      // 旧目录应该被删除
      expect(await oldDir1.exists(), isFalse);
      expect(await oldDir2.exists(), isFalse);
      // 近期目录应该保留
      expect(await recentDir.exists(), isTrue);
    });

    test('日志大小限制', () async {
      await _initializeTrackerFor('日志大小限制');

      // 设置较小的日志大小限制（1MB）
      tracker.maxLogSize = 1;

      // 写入大量日志
      for (int i = 0; i < 1000; i++) {
        tracker.trackCustomEvent(
          'LargeEvent_$i',
          eventData: {
            'data': 'x' * 1000, // 每条日志约 1KB
            'index': i,
          },
        );
      }

      await Future.delayed(const Duration(seconds: 3));

      // 验证文件大小是否受限
      final inspection = await tracker.debugInspectLogStorage();
      for (final relativePath in inspection['files']!) {
        final file = File(p.join(logRootDir.path, relativePath));
        if (file.path.endsWith('.json')) {
          final size = await file.length();
          print('文件 $relativePath 大小: ${(size / 1024).toStringAsFixed(2)} KB');
          // 文件大小应该小于等于限制
          expect(size, lessThanOrEqualTo(1 * 1024 * 1024));
        }
      }
    });

    // 通过归档后的事件断言，确保成功/失败路径和附加数据都不会保存响应正文。
    test('API 诊断事件归档时不包含响应正文', () async {
      await _initializeTrackerFor('API 诊断事件归档时不包含响应正文');
      final requestPath =
          '/api/diagnostic-test-${DateTime.now().microsecondsSinceEpoch}';
      final errorPath = '$requestPath/error';

      await tracker.trackApiRequest(
        requestPath,
        method: Request_Api_Post,
        statusCode: 200,
        extraData: {
          'traceId': 'safe-trace-id',
          'nested': {'responseData': 'success-response-body-fixture'},
        },
        requestData: {'username': 'test', 'password': '***'},
      );

      await tracker.trackApiRequestError(
        errorPath,
        method: Request_Api_Get,
        error: {
          'code': 'fixture-code',
          'responseBody': 'error-response-body-fixture',
        },
        requestData: {'userId': 123},
      );

      await tracker.flushLogs();
      final inspection = await tracker.debugInspectLogStorage();
      expect(inspection['files']!.length, greaterThan(0));
      final events = <Map<String, dynamic>>[];
      for (final relativePath in inspection['files']!) {
        final file = File(p.join(logRootDir.path, relativePath));
        if (!file.path.endsWith('.json')) continue;
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is List) {
          events.addAll(decoded.whereType<Map>().cast<Map<String, dynamic>>());
        }
      }

      final requestEvent = events.singleWhere(
        (event) => event['api_path'] == requestPath,
      );
      final errorEvent = events.singleWhere(
        (event) => event['api_path'] == errorPath,
      );
      expect(requestEvent['extra_data']['traceId'], 'safe-trace-id');
      expect(requestEvent.containsKey('responseData'), isFalse);
      expect(requestEvent['extra_data']['nested'], isEmpty);
      expect(errorEvent['error_data'], {'code': 'fixture-code'});
      final serializedEvents = jsonEncode([requestEvent, errorEvent]);
      expect(serializedEvents, isNot(contains('success-response-body-fixture')));
      expect(serializedEvents, isNot(contains('error-response-body-fixture')));
    });

    test('多线程并发写入日志', () async {
      await _initializeTrackerFor('多线程并发写入日志');

      // 模拟多线程并发写入
      final futures = <Future>[];
      for (int thread = 0; thread < 5; thread++) {
        futures.add(Future(() async {
          for (int i = 0; i < 20; i++) {
            tracker.trackCustomEvent(
              'Thread_${thread}_Event_$i',
              eventData: {'thread': thread, 'index': i},
            );
            await Future.delayed(const Duration(milliseconds: 10));
          }
        }));
      }

      await Future.wait(futures);
      await Future.delayed(const Duration(seconds: 2));

      final inspection = await tracker.debugInspectLogStorage();
      expect(inspection['files']!.length, greaterThan(0));

      print('并发写入完成，生成文件: ${inspection["files"]!.length}');
    });

    test('清空所有日志', () async {
      await _initializeTrackerFor('清空所有日志');

      // 写入一些日志
      for (int i = 0; i < 20; i++) {
        tracker.trackPageView('Page_$i');
      }

      await Future.delayed(const Duration(seconds: 1));

      var inspection = await tracker.debugInspectLogStorage();
      expect(inspection['files']!.length, greaterThan(0));

      // 清空日志
      await tracker.clearLogs();

      inspection = await tracker.debugInspectLogStorage();
      expect(inspection['files']!.length, equals(0));
      expect(inspection['directories']!.length, equals(0));

      print('日志已清空');
    });
  });

  group('加密解密功能测试（独立测试，不依赖插件）', () {
    test('AES-GCM 加密解密循环测试', () async {
      final caseDir = await _prepareCaseDirectory('AES-GCM 加密解密循环测试');
      final logFile = File(p.join(caseDir.path, 'result.txt'));

      const testData = 'Hello, 这是测试数据! 🚀';
      final plainBytes = utf8.encode(testData);

      // 加密
      final key = _deriveTestKey();
      final iv = _generateTestRandomBytes(12);

      final cipher = GCMBlockCipher(AESEngine())
        ..init(
          true,
          AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)),
        );

      final cipherTextWithTag = cipher.process(Uint8List.fromList(plainBytes));

      final payload = BytesBuilder()
        ..add(iv)
        ..add(cipherTextWithTag);

      final encrypted = payload.toBytes();

      print('原始数据长度: ${plainBytes.length} 字节');
      print(
          '加密后长度: ${encrypted.length} 字节 (IV: 12, 密文+Tag: ${encrypted.length - 12})');

      // 解密
      final decrypted = _decryptBytes(encrypted, key);
      final decryptedText = utf8.decode(decrypted);

      expect(decryptedText, equals(testData));
      print('✓ 加密解密测试通过: $decryptedText');

      await logFile.writeAsString(
        '原始数据长度: ${plainBytes.length}\n加密后长度: ${encrypted.length}\n解密结果: $decryptedText\n',
        mode: FileMode.writeOnly,
        flush: true,
      );
    });

    test('密钥派生一致性', () async {
      final caseDir = await _prepareCaseDirectory('密钥派生一致性');
      final logFile = File(p.join(caseDir.path, 'result.txt'));

      final key1 = _deriveTestKey();
      final key2 = _deriveTestKey();

      expect(key1, equals(key2));
      expect(key1.length, equals(32));
      print('✓ 密钥长度: ${key1.length} 字节 (256 bit)');

      await logFile.writeAsString(
        '密钥派生一致性验证通过（不输出密钥内容）\n'
        '长度: ${key1.length}\n',
        mode: FileMode.writeOnly,
        flush: true,
      );
    });

    test('加密大量数据', () async {
      final caseDir = await _prepareCaseDirectory('加密大量数据');
      final logFile = File(p.join(caseDir.path, 'result.txt'));

      // 生成 1MB 测试数据
      final largeData = List.generate(1024 * 1024, (i) => i % 256);
      final plainBytes = Uint8List.fromList(largeData);

      final key = _deriveTestKey();
      final iv = _generateTestRandomBytes(12);

      final stopwatch = Stopwatch()..start();

      // 加密
      final cipher = GCMBlockCipher(AESEngine())
        ..init(true, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
      final cipherTextWithTag = cipher.process(plainBytes);

      final payload = BytesBuilder()
        ..add(iv)
        ..add(cipherTextWithTag);
      final encrypted = payload.toBytes();

      stopwatch.stop();
      final encryptDuration = stopwatch.elapsedMilliseconds;
      print('加密 1MB 数据耗时: ${encryptDuration} ms');

      // 解密
      stopwatch.reset();
      stopwatch.start();
      final decrypted = _decryptBytes(encrypted, key);
      stopwatch.stop();
      final decryptDuration = stopwatch.elapsedMilliseconds;
      print('解密 1MB 数据耗时: ${decryptDuration} ms');

      expect(decrypted.length, equals(plainBytes.length));
      expect(decrypted, equals(plainBytes));
      print('✓ 大数据加密解密测试通过');

      await logFile.writeAsString(
        '加密耗时: ${encryptDuration} ms\n解密耗时: ${decryptDuration} ms\n数据长度: ${plainBytes.length}\n',
        mode: FileMode.writeOnly,
        flush: true,
      );
    });

    test('加密文件格式验证', () async {
      final caseDir = await _prepareCaseDirectory('加密文件格式验证');
      final logFile = File(p.join(caseDir.path, 'result.txt'));

      const testData = 'Test data for format validation';
      final plainBytes = utf8.encode(testData);

      final key = _deriveTestKey();
      final iv = _generateTestRandomBytes(12);

      final cipher = GCMBlockCipher(AESEngine())
        ..init(true, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
      final cipherTextWithTag = cipher.process(Uint8List.fromList(plainBytes));

      final payload = BytesBuilder()
        ..add(iv)
        ..add(cipherTextWithTag);
      final encrypted = payload.toBytes();

      // 验证格式
      expect(encrypted.length, greaterThan(12 + 16)); // IV + 至少有数据 + Tag

      // 验证 IV
      final extractedIv = Uint8List.view(encrypted.buffer, 0, 12);
      expect(extractedIv, equals(iv));

      print('✓ 加密格式验证通过');
      print('  - 总长度: ${encrypted.length} 字节');
      print('  - IV长度: 12 字节');
      print('  - 密文+Tag长度: ${encrypted.length - 12} 字节');

      await logFile.writeAsString(
        '总长度: ${encrypted.length}\nIV长度: 12\n密文+Tag长度: ${encrypted.length - 12}\n',
        mode: FileMode.writeOnly,
        flush: true,
      );
    });

    // test('错误密钥解密应该失败', () async {
    //   const testData = 'Secret data';
    //   final plainBytes = utf8.encode(testData);

    //   // 使用正确密钥加密
    //   final correctKey = _deriveTestKey();
    //   final iv = _generateTestRandomBytes(12);

    //   final cipher = GCMBlockCipher(AESEngine())
    //     ..init(true, AEADParameters(KeyParameter(correctKey), 128, iv, Uint8List(0)));
    //   final cipherTextWithTag = cipher.process(Uint8List.fromList(plainBytes));

    //   final payload = BytesBuilder()
    //     ..add(iv)
    //     ..add(cipherTextWithTag);
    //   final encrypted = payload.toBytes();

    //   // 使用错误密钥尝试解密
    //   final wrongKey = Uint8List.fromList(List.generate(32, (i) => 255 - i));

    //   expect(
    //     () => _decryptBytes(encrypted, wrongKey),
    //     throwsA(isA<StateError>()),
    //   );

    //   print('✓ 错误密钥解密失败（符合预期）');
    // });

    test('模拟完整的文件加密解密流程', () async {
      final tempDir = await _prepareCaseDirectory('模拟完整的文件加密解密流程');
      final testFile = File(p.join(tempDir.path, 'test.json'));

      final testData = {
        'logs': [
          {
            'event': 'page_view',
            'page': 'HomePage',
            'timestamp': DateTime.now().toIso8601String()
          },
          {
            'event': 'button_click',
            'button': 'LoginButton',
            'timestamp': DateTime.now().toIso8601String()
          },
        ]
      };

      await testFile.writeAsString(jsonEncode(testData));
      print('创建测试文件: ${testFile.path}');

      // 加密文件
      final plainBytes = await testFile.readAsBytes();
      final key = _deriveTestKey();
      final iv = _generateTestRandomBytes(12);

      final cipher = GCMBlockCipher(AESEngine())
        ..init(true, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
      final cipherTextWithTag = cipher.process(plainBytes);

      final payload = BytesBuilder()
        ..add(iv)
        ..add(cipherTextWithTag);

      final encryptedFile = File('${testFile.path}.enc');
      await encryptedFile.writeAsBytes(payload.toBytes());
      print('加密文件: ${encryptedFile.path}');

      // 解密文件
      final encryptedBytes = await encryptedFile.readAsBytes();
      final decryptedBytes = _decryptBytes(encryptedBytes, key);

      final decryptedFile = File('${testFile.path}.decrypted');
      await decryptedFile.writeAsBytes(decryptedBytes);
      print('解密文件: ${decryptedFile.path}');

      // 验证内容一致
      final originalContent = await testFile.readAsString();
      final decryptedContent = await decryptedFile.readAsString();

      expect(decryptedContent, equals(originalContent));

      final originalJson = jsonDecode(originalContent);
      final decryptedJson = jsonDecode(decryptedContent);
      expect(decryptedJson, equals(originalJson));

      print('✓ 完整文件加密解密流程测试通过');

      final manifestFile = File(p.join(tempDir.path, 'result.txt'));
      await manifestFile.writeAsString(
        '原始文件: ${testFile.path}\n加密文件: ${encryptedFile.path}\n解密文件: ${decryptedFile.path}\n',
        mode: FileMode.writeOnly,
        flush: true,
      );
    });
  });
}

// ========== 辅助函数 ==========

/// 解密加密文件
Future<Uint8List?> _decryptFile(File encryptedFile) async {
  try {
    final encryptedBytes = await encryptedFile.readAsBytes();
    final key = _deriveTestKey();
    return _decryptBytes(encryptedBytes, key);
  } catch (e) {
    print('解密失败: $e');
    return null;
  }
}

/// 解密字节数据
Uint8List _decryptBytes(Uint8List data, Uint8List key) {
  const ivLength = 12;
  const tagLengthBits = 128;

  if (data.length <= ivLength + (tagLengthBits ~/ 8)) {
    throw ArgumentError('密文长度异常');
  }

  final iv = Uint8List.view(data.buffer, data.offsetInBytes, ivLength);
  final cipherInput = Uint8List.view(
    data.buffer,
    data.offsetInBytes + ivLength,
    data.length - ivLength,
  );

  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      false,
      AEADParameters(KeyParameter(key), tagLengthBits, iv, Uint8List(0)),
    );

  return cipher.process(cipherInput);
}

/// 派生测试密钥（与 user_tracker.dart 中逻辑一致）
Uint8List _deriveTestKey() {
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

/// 生成测试用随机字节
Uint8List _generateTestRandomBytes(int length) {
  final bytes = Uint8List(length);
  for (var i = 0; i < length; i++) {
    bytes[i] = i % 256;
  }
  return bytes;
}

/// 格式化日期为目录名（YYYY_MM_DD）
String _formatDateForDir(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}_'
      '${date.month.toString().padLeft(2, '0')}_'
      '${date.day.toString().padLeft(2, '0')}';
}
