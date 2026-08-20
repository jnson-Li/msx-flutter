import 'dart:io';
import 'dart:convert';
import 'dart:math';

// =======================================================
// 🔧 配置区域 ----- 字符串常量 处理脚本
// =======================================================

class Config {
// 扫描的目标目录 (相对路径)
  static const String relativeTargetDir = 'lib';

// 生成的加密文件路径 (建议放在核心目录)
  static const String relativeOutputFile = 'lib/core/app_secrets.dart';

// 1. 忽略的文件夹
  static const List<String> ignoredFolders = [
    'test',
    'generated',
    'l10n',
    'build',
    '.dart_tool'
  ];

// 2. 忽略的特定文件名 (全匹配)
  static const List<String> ignoredFiles = [
    'app_secrets.dart', // 必须忽略自己
    'firebase_options.dart',
    'generated_plugin_registrant.dart',
    'cex_host_event_obs.dart',
    'cex_native_events.dart',
    'cex_pay_order_record_status.dart' // case
  ];

// 3. [新增] 忽略的文件后缀 (重要！)
// 只要文件名以这些结尾，统统跳过。
  static const List<String> ignoredSuffixes = [
    '.g.dart', // JsonSerializable / Retrofit 生成文件
    '.freezed.dart', // Freezed 生成文件
    '.dao.dart', // 数据库访问对象 (Drift/Floor)
    '.sql.dart', // SQL 映射文件
    '.ext.dart', // 扩展文件 (根据你截图需求)
    '.gen.dart', // FlutterGen 生成文件
    '.config.dart', // Injectable 配置
    '_generated.dart' // 其他生成文件
  ];

// 4. 忽略特定的常量名 (白名单)
  static const List<String> ignoredConstants = [
    'subTabExchange',
    'CHANNEL_CODE',
  ];
}

// =======================================================
// 🚀 脚本主逻辑
// =======================================================

void main() {
  final obfuscator = ConstantObfuscator();
  obfuscator.run();
}

class ConstantObfuscator {
  final Map<String, String> _stringMap = {};
  String _projectRoot = '';
  String _packageName = '';
  String _importStatement = '';

  final RegExp _pattern = RegExp(
    r'(.*\bstatic\s+const\s+(?:String\s+)?([a-zA-Z0-9_]+)\s*=\s*)(["\x27])((?:(?!\$|\\).)*)(["\x27])\s*;',
    multiLine: false,
  );

  void run() {
    print('🚀 [Flutter] 常量混淆脚本启动 (后缀过滤版)...');

    if (!_setupPaths()) return;
    if (!_fetchPackageName()) return;

    final importPath = Config.relativeOutputFile.replaceFirst('lib/', '');
    _importStatement = "import 'package:$_packageName/$importPath';";
    print('📦 项目包名: $_packageName');

    final targetPath = '$_projectRoot/${Config.relativeTargetDir}';
    final outputPath = '$_projectRoot/${Config.relativeOutputFile}';

    final dir = Directory(targetPath);
    if (!dir.existsSync()) {
      print('❌ 目录不存在: $targetPath');
      return;
    }

    final files = _scanFiles(dir);
    print('📊 扫描范围: ${files.length} 个 Dart 文件 (已过滤生成文件)');

// 1. 收集阶段
    for (final file in files) {
      _collectStrings(file);
    }

    print('✅ 识别到 ${_stringMap.length} 个唯一常量字符串');

    if (_stringMap.isEmpty) {
      print('⚠️ 未发现符合条件的字符串，脚本结束。');
      return;
    }

// 2. 生成 Secrets 文件
    _generateSecretFile(outputPath);

// 3. 替换与修复阶段
    print('🔄 开始执行代码替换与依赖修复...');
    int modifiedCount = 0;
    for (final file in files) {
      if (_replaceConstantsInFile(file)) {
        modifiedCount++;
      }
    }

    print('\n🎉 全部完成！');
    print('📝 修改文件数: $modifiedCount');
    print('👉 加密存储于: $outputPath');
    print('⚠️ [注意] 请运行 "flutter pub get" 并检查代码。');
  }

// -------------------------------------------------------
// 环境准备
// -------------------------------------------------------

  bool _setupPaths() {
    final current = Directory.current;
    if (File('${current.path}/pubspec.yaml').existsSync()) {
      _projectRoot = current.path;
      return true;
    }
    if (current.path.endsWith('scripts')) {
      _projectRoot = current.parent.path;
      return true;
    }
    print('❌ 错误：请在 Flutter 项目根目录或 scripts 目录下运行。');
    return false;
  }

  bool _fetchPackageName() {
    final pubspecFile = File('$_projectRoot/pubspec.yaml');
    if (!pubspecFile.existsSync()) {
      print('❌ 找不到 pubspec.yaml');
      return false;
    }
    final lines = pubspecFile.readAsLinesSync();
    for (final line in lines) {
      if (line.trim().startsWith('name:')) {
        _packageName = line.split(':')[1].trim();
        return true;
      }
    }
    print('❌ 无法解析 pubspec.yaml');
    return false;
  }

// -------------------------------------------------------
// 1. 收集
// -------------------------------------------------------

  void _collectStrings(File file) {
    try {
      final content = file.readAsStringSync();
      final matches = _pattern.allMatches(content);

      for (final match in matches) {
        final varNameInCode = match.group(2)!;
        final rawContent = match.group(4)!;

        if (Config.ignoredConstants.contains(varNameInCode)) {
          continue;
        }

        if (rawContent.length > 1) {
          if (!_stringMap.containsKey(rawContent)) {
            _stringMap[rawContent] =
                _generateVariableName(varNameInCode, rawContent);
          }
        }
      }
    } catch (e) {
// ignore
    }
  }

// -------------------------------------------------------
// 2. 核心替换逻辑
// -------------------------------------------------------

  bool _replaceConstantsInFile(File file) {
    try {
      final content = file.readAsStringSync();
      final lines = content.split('\n');
      bool modified = false;
      final newLines = <String>[];

      for (final line in lines) {
        final match = _pattern.firstMatch(line);
        bool lineProcessed = false;

// --- 场景 A: 这是一个需要加密的常量 ---
        if (match != null) {
          final prefix = match.group(1)!;
          final varNameInCode = match.group(2)!;
          final rawContent = match.group(4)!;

          if (Config.ignoredConstants.contains(varNameInCode)) {
            newLines.add(line);
            continue;
          }

          if (_stringMap.containsKey(rawContent)) {
            final secretVarName = _stringMap[rawContent]!;
            String newPrefix =
                prefix.replaceAll('static const', 'static final');
            newLines.add('$newPrefix AppSecrets.$secretVarName;');
            modified = true;
            lineProcessed = true;
          }
        }

// --- 场景 B: 依赖插值的 static const ---
        if (!lineProcessed) {
          final trimmed = line.trim();
          if (trimmed.startsWith('static const') && line.contains(r'$')) {
            final fixedLine = line.replaceFirst('static const', 'static final');
            newLines.add(fixedLine);
            if (fixedLine != line) modified = true;
            lineProcessed = true;
          }
        }

// --- 场景 C: 依赖插值的局部 const ---
        if (!lineProcessed) {
          final trimmed = line.trim();
          if (trimmed.startsWith('const ') && line.contains(r'$')) {
            final fixedLine = line.replaceFirst('const ', 'final ');
            newLines.add(fixedLine);
            if (fixedLine != line) modified = true;
            lineProcessed = true;
          }
        }

        if (!lineProcessed) {
          newLines.add(line);
        }
      }

      if (modified) {
        final finalLines = _injectImportIfNeeded(newLines);
        file.writeAsStringSync(finalLines.join('\n'));
        print('  📝 修改: ${file.uri.pathSegments.last}');
        return true;
      }
    } catch (e) {
      print('❌ 处理文件失败: ${file.path}');
    }
    return false;
  }

  List<String> _injectImportIfNeeded(List<String> lines) {
    for (final line in lines) {
      if (line.contains(_importStatement)) return lines;
    }

    int insertIndex = 0;
    bool foundImport = false;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.startsWith('library ')) {
        insertIndex = i + 1;
      } else if (line.startsWith('import ') || line.startsWith('export ')) {
        foundImport = true;
        insertIndex = i + 1;
      } else if (foundImport && line.isEmpty) {
// keep after imports
      } else if (!line.startsWith('//') &&
          !line.startsWith('import') &&
          !line.startsWith('export') &&
          line.isNotEmpty) {
        break;
      }
    }

    final result = List<String>.from(lines);
    result.insert(insertIndex, _importStatement);
    return result;
  }

// -------------------------------------------------------
// 3. 生成加密文件
// -------------------------------------------------------

  void _generateSecretFile(String path) {
    final buffer = StringBuffer();

    buffer.writeln("import 'dart:convert';");
    buffer.writeln();
    buffer.writeln("/// 🔒 自动生成的字符串加密配置");
    buffer.writeln("class AppSecrets {");
    buffer.writeln("  // 运行时异或解密");
    buffer.writeln("  static String _r(List<int> data, int key) {");
    buffer.writeln("    final decoded = data.map((e) => e ^ key).toList();");
    buffer.writeln("    return utf8.decode(decoded);");
    buffer.writeln("  }");
    buffer.writeln();

    final sortedKeys = _stringMap.keys.toList()..sort();
    final random = Random();

    for (final key in sortedKeys) {
      final varName = _stringMap[key]!;
      final salt = random.nextInt(254) + 1;
      final bytes = utf8.encode(key);
      final encrypted = bytes.map((e) => e ^ salt).toList();
      final bytesString = encrypted.join(', ');

      buffer.writeln("  /// 原文: $key");
      buffer.writeln(
          "  static String get $varName => _r([$bytesString], $salt);");
      buffer.writeln();
    }

    buffer.writeln("}");

    final file = File(path);
    if (!file.parent.existsSync()) {
      file.parent.createSync(recursive: true);
    }
    file.writeAsStringSync(buffer.toString());
  }

// -------------------------------------------------------
// 辅助工具 (含后缀过滤逻辑)
// -------------------------------------------------------

  String _generateVariableName(String originalVarName, String content) {
    int hash = 5381;
    for (var i = 0; i < content.length; i++) {
      hash = ((hash << 5) + hash) + content.codeUnitAt(i);
    }
    final hexHash = (hash & 0xFFFFFFFF).toRadixString(16);
    return 'k_${originalVarName}_$hexHash';
  }

  List<File> _scanFiles(Directory dir) {
    final files = <File>[];
    try {
      final entities = dir.listSync(recursive: true);
      for (final entity in entities) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final filename = entity.uri.pathSegments.last;
          bool ignored = false;

// 1. 检查目录黑名单
          for (final ignoreDir in Config.ignoredFolders) {
            if (entity.path.contains('/$ignoreDir/')) {
              ignored = true;
              break;
            }
          }
          if (ignored) continue;

// 2. 检查特定文件名黑名单
          if (Config.ignoredFiles.contains(filename)) {
            continue;
          }

// 3. [新增] 检查文件后缀黑名单 (.g.dart, .dao.dart 等)
          for (final suffix in Config.ignoredSuffixes) {
            if (filename.endsWith(suffix)) {
              ignored = true;
// print('  🙈 跳过生成文件: $filename'); // 可以开启日志查看跳过了哪些
              break;
            }
          }
          if (ignored) continue;

          files.add(entity);
        }
      }
    } catch (e) {
      print('扫描目录出错: $e');
    }
    return files;
  }
}

// 这是一个完整、修复了所有已知问题（包括 **自动引入头文件** 和 **`const` 依赖链断裂** 问题）的最终版 Dart 脚本。
//
// ### 脚本功能清单
// 1.  **自动定位**：自动识别 Flutter 项目根目录。
// 2.  **自动包名**：读取 `pubspec.yaml` 获取包名，生成正确的 `import` 路径。
// 3.  **精准加密**：只加密 `static const String var = "value";` 格式的纯字符串。
// 4.  **自动降级**：
// *   将加密变量从 `const` 改为 `final`。
// *   **关键修复**：将所有包含插值 `$` 的 `static const` 也自动降级为 `static final`，防止因依赖关系导致的编译错误。
// 5.  **自动引入**：在修改过的文件中自动插入 `import 'package:xxx/core/app_secrets.dart';`。
//
// ---
//
// ### 使用方法
//
// 1.  在 Flutter 项目根目录终端运行：
// ```bash
// dart scripts/obfuscate_string_constants_flutter.dart
// ```
// 2.  运行格式化命令美化生成的代码：
// ```bash
// dart format scripts/obfuscate_string_constants_flutter.dart
// ```
// 3.  编译检查：
// ```bash
// flutter clean
// flutter pub get
// flutter build ios --no-codesign
// ```
