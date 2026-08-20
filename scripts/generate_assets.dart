import 'dart:io';
import 'package:path/path.dart' as path;

const _supportedExtensions = ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg', '.js', '.html', '.json', '.riv', '.mp4',];
const _extPrefixMap = {
  '.png': 'assetPng',
  '.jpg': 'assetJpg',
  '.jpeg': 'assetJpeg',
  '.gif': 'assetGif',
  '.webp': 'assetWebp',
  '.svg': 'assetSvg',
  '.js': 'assetJs',
  '.html': 'assetHtml',
  '.json': 'assetJson',
  '.riv': 'assetRiv',
  '.mp4': 'assetVideo',
};

void main() {
  final currentDir = Directory.current;
  final assetsDir = Directory(path.join(currentDir.path, 'assets'));

  if (!assetsDir.existsSync()) {
    print('Error: Assets directory not found at ${assetsDir.path}');
    return;
  }

  final dirFilesMap = <String, List<File>>{};

  // 扫描所有支持的文件
  assetsDir.listSync(recursive: true).forEach((entity) {
    if (entity is File) {
      final ext = path.extension(entity.path).toLowerCase();
      if (!_supportedExtensions.contains(ext)) return;

      final relativePath = path.relative(entity.path, from: assetsDir.path);
      final dir = path
          .dirname(relativePath)
          .replaceAll(RegExp(r'[\\/]'), '/') // 统一斜杠方向
          .replaceAll(RegExp(r'^\./?'), ''); // 去除当前目录标记

      dirFilesMap.putIfAbsent(dir, () => []).add(entity);
    }
  });

  final buffer = StringBuffer();

  // 生成 Dart 类
  dirFilesMap.forEach((dir, files) {
    final className = _getClassName(dir);
    buffer
      ..writeln('class $className {')
      ..writeln('  $className._();\n');

    final uniqueNames = <String, int>{};
    for (final file in files) {
      final varName = _getVarName(file);
      final count = (uniqueNames[varName] ?? 0) + 1;
      uniqueNames[varName] = count;

      final suffix = count > 1 ? 'V${count - 1}' : '';
      final assetPath = path.relative(file.path, from: currentDir.path).replaceAll(r'\', '/');

      buffer.writeln('  static const String $varName$suffix = \'$assetPath\';');
    }

    buffer.writeln('}\n');
  });

  // 输出文件
  final outputFile = File(path.join(currentDir.path, 'lib', 'generated', 'jc_assets.dart'));
  outputFile.createSync(recursive: true);
  outputFile.writeAsStringSync(buffer.toString());
}

/// 生成符合 Dart 类名规范的类名称（数字开头自动加 D 前缀）
String _getClassName(String dir) {
  final cleanedDir = dir.replaceAll(RegExp(r'^/|/$'), '');
  if (cleanedDir.isEmpty) return 'RootAsset';

  return cleanedDir.split('/').map((part) {
        return part.split(RegExp(r'[-_]')).map((word) {
          if (word.isEmpty) return '';
          return _capitalizeWithDigitCheck(word);
        }).join();
      }).join() +
      'Asset';
}

/// 检测数字开头并添加前缀
String _capitalizeWithDigitCheck(String word) {
  final firstChar = word.isNotEmpty ? word[0] : '';
  final hasLeadingDigit = RegExp(r'^[0-9]').hasMatch(firstChar);
  final processedWord = hasLeadingDigit ? 'D${_capitalize(word)}' : _capitalize(word);
  return processedWord;
}
String _capitalize(String word) {
  if (word.isEmpty) return '';
  return word[0].toUpperCase() + word.substring(1).toLowerCase();
}

/// 生成资源前缀+驼峰文件名
String _getVarName(File file) {
  final ext = path.extension(file.path).toLowerCase();
  final prefix = _extPrefixMap[ext] ?? 'assetUnknown';

  final name = path.basenameWithoutExtension(file.path);
  final cleanedName = name.replaceAll(RegExp(r'[\s_\-@]+'), ' ');
  final words = cleanedName.split(' ');

  final processedWords = words
      .map((word) {
        final cleanedWord = word.replaceAll('jubit', '');
        return cleanedWord.isNotEmpty ? _capitalize(cleanedWord) : '';
      })
      .where((w) => w.isNotEmpty)
      .toList();

  return prefix + processedWords.join();
}
