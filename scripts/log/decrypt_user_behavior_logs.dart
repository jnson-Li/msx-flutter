import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart';

Future<void> main(List<String> args) async {
  try {
    await _run(args);
  } catch (error, stackTrace) {
    stderr.writeln('解密失败: $error');
    stderr.writeln(stackTrace);
    exitCode = 1;
  }
}

Future<void> _run(List<String> args) async {
  final scriptDir = File.fromUri(Platform.script).parent;
  final logsDir = Directory(p.join(scriptDir.parent.path, 'logs'));
  final params = _parseArgs(args);

  final inputPath = params['input'];
  final searchDir = logsDir.existsSync() ? logsDir : scriptDir;
  final inputFile = inputPath != null
      ? File(_resolvePath(searchDir, inputPath))
      : await _detectDefaultEncryptedFile(searchDir);

  if (inputFile == null || !await inputFile.exists()) {
    stderr.writeln(
        '未找到待解密文件。请使用 --input 指定路径，或将 *.zip.enc 文件放在 ${searchDir.path}');
    exitCode = 64;
    return;
  }

  final outputPath = params['output'] ?? _defaultOutputPath(inputFile.path);
  final outputFile = File(_resolvePath(searchDir, outputPath));

  stdout.writeln('待解密文件: ${inputFile.path}');
  stdout.writeln('输出文件: ${outputFile.path}');

  final encryptedBytes = await inputFile.readAsBytes();
  final keyCandidate = _obtainKey(params);

  try {
    final decryptedBytes = _decrypt(encryptedBytes, keyCandidate);
    await outputFile.writeAsBytes(decryptedBytes, flush: true);
    stdout.writeln('解密完成，明文大小: ${decryptedBytes.length} 字节');
    
    // 自动解压
    await _unzipFile(outputFile, params);
  } catch (error) {
    stderr.writeln('解密失败：请确认密钥是否正确。错误: $error');
    exitCode = 65;
  }
}

Map<String, String> _parseArgs(List<String> args) {
  final result = <String, String>{};

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (!arg.startsWith('-')) continue;

    String? value;
    String key;

    if (arg.contains('=')) {
      final parts = arg.split('=');
      key = parts.first;
      value = parts.sublist(1).join('=');
    } else {
      key = arg;
      if (i + 1 < args.length && !args[i + 1].startsWith('-')) {
        value = args[++i];
      }
    }

    switch (key) {
      case '--key':
      case '-k':
        if (value != null) result['key'] = value;
        break;
      case '--input':
      case '-i':
        if (value != null) result['input'] = value;
        break;
      case '--output':
      case '-o':
        if (value != null) result['output'] = value;
        break;
      default:
        stderr.writeln('未知参数: $key');
    }
  }

  return result;
}

String _resolvePath(Directory baseDir, String path) {
  String normalized = path.trim();
  if (normalized.startsWith('logs/')) {
    normalized = normalized.substring(5);
  } else if (normalized.startsWith('log/')) {
    normalized = normalized.substring(4);
  }

  final candidate = File(normalized);
  if (candidate.isAbsolute) {
    return candidate.path;
  }
  return File(p.join(baseDir.path, normalized)).path;
}

Future<File?> _detectDefaultEncryptedFile(Directory dir) async {
  final candidates = <File>[];

  await for (final entity in dir.list(followLinks: false)) {
    if (entity is! File) continue;
    final path = entity.path;
    if (path.endsWith('.zip.enc') || path.endsWith('.enc')) {
      candidates.add(entity);
    }
  }

  if (candidates.isEmpty) {
    return null;
  }

  candidates.sort((a, b) {
    final aTime = a.statSync().modified;
    final bTime = b.statSync().modified;
    return bTime.compareTo(aTime);
  });

  return candidates.first;
}

String _defaultOutputPath(String inputPath) {
  if (inputPath.endsWith('.enc')) {
    return inputPath.substring(0, inputPath.length - 4);
  }
  return '$inputPath.decrypted.zip';
}

Uint8List _obtainKey(Map<String, String> params) {
  final keyHex = params['key'] ?? Platform.environment['USER_BEHAVIOR_LOG_AES_KEY'];
  if (keyHex != null && keyHex.trim().isNotEmpty) {
    try {
      final keyBytes = _decodeHex(keyHex.trim());
      if (keyBytes.length == 32) {
        stdout.writeln('使用外部提供的密钥');
        return keyBytes;
      } else {
        stderr.writeln('密钥长度必须为 256 bit (64 个十六进制字符)，当前长度: ${keyBytes.length * 8} bit');
      }
    } on FormatException catch (error) {
      stderr.writeln('密钥格式错误: $error');
    }
  }

  stdout.writeln('未提供有效密钥，使用默认密钥 juApp2025');
  return _deriveDefaultKey();
}

Uint8List _decrypt(Uint8List data, Uint8List key) {
  const ivLength = 12;
  const tagLengthBits = 128;

  if (data.length <= ivLength + (tagLengthBits ~/ 8)) {
    throw ArgumentError('密文长度异常，无法提取 IV 与认证标签');
  }

  final iv = Uint8List.view(data.buffer, data.offsetInBytes, ivLength);
  final cipherInput = Uint8List.view(
    data.buffer,
    data.offsetInBytes + ivLength,
    data.length - ivLength,
  );

  try {
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(KeyParameter(key), tagLengthBits, iv, Uint8List(0)),
      );

    return cipher.process(cipherInput);
  } catch (error) {
    throw StateError('解密失败：认证标签不匹配，文件可能被篡改或密钥错误 ($error)');
  }
}

Uint8List _decodeHex(String hex) {
  final sanitized = hex.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
  if (sanitized.length % 2 != 0) {
    throw const FormatException('十六进制密钥长度必须为偶数');
  }

  final result = Uint8List(sanitized.length ~/ 2);
  for (var i = 0; i < sanitized.length; i += 2) {
    final byte = sanitized.substring(i, i + 2);
    result[i ~/ 2] = int.parse(byte, radix: 16);
  }
  return result;
}

Uint8List _deriveDefaultKey() {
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

Future<void> _unzipFile(File zipFile, Map<String, String> params) async {
  try {
    // 确定解压目录：默认为 zip 文件同目录下的同名文件夹
    final zipDir = zipFile.parent;
    final zipName = p.basenameWithoutExtension(p.basenameWithoutExtension(zipFile.path));
    final extractDir = Directory(p.join(zipDir.path, zipName));
    
    stdout.writeln('开始解压到: ${extractDir.path}');
    
    // 如果目录已存在，先删除
    if (await extractDir.exists()) {
      stdout.writeln('删除已存在的目录: ${extractDir.path}');
      await extractDir.delete(recursive: true);
    }
    
    // 创建解压目录
    await extractDir.create(recursive: true);
    
    // 使用系统 unzip 命令解压
    final result = await Process.run(
      'unzip',
      ['-q', '-o', zipFile.path, '-d', extractDir.path],
    );
    
    if (result.exitCode == 0) {
      stdout.writeln('✓ 解压完成！');
      stdout.writeln('解压目录: ${extractDir.path}');
      
      // 列出解压后的内容
      final contents = await extractDir.list().toList();
      if (contents.isNotEmpty) {
        stdout.writeln('\n解压内容 (${contents.length} 项):');
        for (final item in contents.take(10)) {
          final name = p.basename(item.path);
          final type = item is Directory ? '[目录]' : '[文件]';
          stdout.writeln('  $type $name');
        }
        if (contents.length > 10) {
          stdout.writeln('  ... 还有 ${contents.length - 10} 项');
        }
      }
    } else {
      stderr.writeln('解压失败: ${result.stderr}');
      stderr.writeln('请手动解压: ${zipFile.path}');
    }
  } catch (error) {
    stderr.writeln('解压出错: $error');
    stderr.writeln('解密后的 zip 文件位于: ${zipFile.path}');
    stderr.writeln('请手动解压查看日志。');
  }
}

