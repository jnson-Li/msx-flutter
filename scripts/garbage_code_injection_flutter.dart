import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Flutter 源码控制流混淆脚本
///
/// 用法:
///   dart run scripts/garbage_code_injection_flutter.dart <目标目录> [选项]
///
/// 选项:
///   --config <path>   配置文件路径，默认 scripts/garbage_code_config_flutter.json
///   --no-cache        忽略已有缓存，重新生成垃圾代码（仍会写回缓存文件）
///   --dry-run         只统计，不写入源文件
///
/// 缓存:
///   首次注入会将垃圾代码写入 garbageCodeCachePath（配置项）。
///   后续运行复用缓存以保持二进制稳定；删除缓存文件可全量重新生成。

void main(List<String> args) async {
  final parsed = _parseArgs(args);
  if (parsed == null) exit(1);

  final config = await ObfuscationConfig.load(parsed.configPath);
  if (config.helperImportPath.isEmpty) {
    stdout.writeln('未配置辅助类路径，跳过源码处理');
    return;
  }
  final injector = ObfuscationInjector(
    config: config,
    useCache: !parsed.noCache,
    dryRun: parsed.dryRun,
  );

  print('\n🚀 开始执行 Flutter 源码混淆...');
  print('📂 目标目录: ${parsed.targetDir}');
  print('⚙️  配置文件: ${parsed.configPath}');
  print('🔧 辅助类: ${config.helperClassName}.${config.safeMethod}()');
  print('🚫 忽略文件夹: ${config.folderBlacklist}');
  if (parsed.noCache) print('⚠️  已禁用缓存读取（将重新生成垃圾代码）');
  if (parsed.dryRun) print('🔍 Dry-run 模式：不会写入文件');
  print('---------------------------------------------------------');

  await injector.run(parsed.targetDir);
}

class _ParsedArgs {
  final String targetDir;
  final String configPath;
  final bool noCache;
  final bool dryRun;

  _ParsedArgs({
    required this.targetDir,
    required this.configPath,
    required this.noCache,
    required this.dryRun,
  });
}

_ParsedArgs? _parseArgs(List<String> args) {
  if (args.isEmpty || args.first.startsWith('--')) {
    print('❌ 错误: 请提供目标目录。');
    print('示例: dart run scripts/garbage_code_injection_flutter.dart lib');
    print('      dart run scripts/garbage_code_injection_flutter.dart lib --config scripts/garbage_code_config_flutter.json');
    return null;
  }

  var configPath = 'scripts/garbage_code_config_flutter.json';
  var noCache = false;
  var dryRun = false;
  final positional = <String>[];

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--config') {
      if (i + 1 >= args.length) {
        print('❌ --config 需要指定文件路径');
        return null;
      }
      configPath = args[++i];
    } else if (arg == '--no-cache') {
      noCache = true;
    } else if (arg == '--dry-run') {
      dryRun = true;
    } else if (!arg.startsWith('--')) {
      positional.add(arg);
    } else {
      print('❌ 未知参数: $arg');
      return null;
    }
  }

  if (positional.isEmpty) {
    print('❌ 错误: 请提供目标目录。');
    return null;
  }

  return _ParsedArgs(
    targetDir: positional.first,
    configPath: configPath,
    noCache: noCache,
    dryRun: dryRun,
  );
}

// ---------------------------------------------------------------------------
// 配置
// ---------------------------------------------------------------------------

class ObfuscationConfig {
  final String packageName;
  final String helperClassName;
  final String helperImportPath;
  final String safeMethod;
  final String riskMethod;
  final String varPrefix;
  final String garbageCodeCachePath;
  final List<String> folderBlacklist;
  final List<String> fileBlacklist;
  final List<String> methodBlacklist;

  ObfuscationConfig({
    required this.packageName,
    required this.helperClassName,
    required this.helperImportPath,
    required this.safeMethod,
    required this.riskMethod,
    required this.varPrefix,
    required this.garbageCodeCachePath,
    required this.folderBlacklist,
    required this.fileBlacklist,
    required this.methodBlacklist,
  });

  String get targetImport =>
      "import 'package:$packageName/$helperImportPath';";

  static Future<ObfuscationConfig> load(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw StateError('配置文件不存在: $path');
    }
    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return ObfuscationConfig.fromJson(json);
  }

  factory ObfuscationConfig.fromJson(Map<String, dynamic> json) {
    List<String> listOf(String key) =>
        (json[key] as List<dynamic>? ?? []).cast<String>();

    return ObfuscationConfig(
      packageName: json['packageName'] as String? ?? '',
      helperClassName: json['helperClassName'] as String? ?? '',
      helperImportPath:
          json['helperImportPath'] as String? ?? '',
      safeMethod: json['safeMethod'] as String? ?? '',
      riskMethod: json['riskMethod'] as String? ?? '',
      varPrefix: json['varPrefix'] as String? ?? '',
      garbageCodeCachePath:
          json['garbageCodeCachePath'] as String? ?? 'scripts/garbagecode.json',
      folderBlacklist: listOf('folderBlacklist'),
      fileBlacklist: listOf('fileBlacklist'),
      methodBlacklist: listOf('methodBlacklist'),
    );
  }
}

// ---------------------------------------------------------------------------
// 垃圾代码生成器
// ---------------------------------------------------------------------------

class JunkCodeGenerator {
  JunkCodeGenerator({
    required this.varPrefix,
    required this.cachePath,
    required this.useCache,
  });

  final String varPrefix;
  final String cachePath;
  final bool useCache;

  Map<String, String>? _cache;
  int _generationCounter = 0;

  Map<String, String> get _cacheStore {
    _cache ??= _loadCache();
    return _cache!;
  }

  Map<String, String> _loadCache() {
    final file = File(cachePath);
    if (!file.existsSync()) return {};
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      return json.map((k, v) => MapEntry(k, v as String));
    } catch (e) {
      print('⚠️ 读取垃圾代码缓存失败: $e');
      return {};
    }
  }

  void persistCache() {
    if (_cache == null) return;
    try {
      File(cachePath).writeAsStringSync(jsonEncode(_cache));
    } catch (e) {
      print('⚠️ 保存垃圾代码缓存失败: $e');
    }
  }

  String generate(String className, String methodName) {
    final key = '${className}_$methodName';
    final store = _cacheStore;

    if (useCache && store.containsKey(key)) {
      return store[key]!;
    }

    // 无缓存时使用高熵随机源，每次生成结果不同
    final entropy = Random.secure().nextInt(1 << 31);
    final random = Random(
      entropy ^
          key.hashCode ^
          DateTime.now().microsecondsSinceEpoch ^
          (_generationCounter++ * 9973),
    );

    final builder = _JunkBlockBuilder(varPrefix: varPrefix, random: random);
    final junkCode = builder.build();

    store[key] = junkCode;
    return junkCode;
  }
}

class _JunkBlockBuilder {
  _JunkBlockBuilder({required this.varPrefix, required this.random});

  final String varPrefix;
  final Random random;
  final Map<String, String> _varCache = {};

  static const _indent = '      ';

  static const _nouns = [
    'total',
    'count',
    'score',
    'buffer',
    'result',
    'config',
    'items',
    'timestamp',
    'duration',
    'payload',
    'pattern',
    'message',
    'cache',
    'offset',
    'token',
    'handler',
    'snapshot',
    'metric',
    'cursor',
    'segment',
  ];

  static const _adjectives = [
    'temp',
    'local',
    'current',
    'active',
    'cached',
    'global',
    'pending',
    'rolling',
    'inline',
    'shadow',
  ];

  static const _comments = [
    'Sync checkpoint',
    'Runtime probe',
    'Deferred validation',
    'Local aggregation',
    'Session marker',
    'Pipeline guard',
    'State reconcile',
    'Buffer flush',
    'Metric rollup',
    'Context refresh',
  ];

  String build() {
    final templates = _allTemplates();
    return templates[random.nextInt(templates.length)]();
  }

  String _var([String? hint]) {
    final key = hint ?? 'v${random.nextInt(99999)}';
    if (_varCache.containsKey(key)) return _varCache[key]!;

    final noun = _nouns[random.nextInt(_nouns.length)];
    final adj = _adjectives[random.nextInt(_adjectives.length)];
    final suffix = random.nextInt(9000) + 1000;
    var name = '$adj${noun[0].toUpperCase()}${noun.substring(1)}$suffix';

    if (varPrefix.isNotEmpty) {
      name = '$varPrefix${name[0].toUpperCase()}${name.substring(1)}';
    }

    _varCache[key] = name;
    return name;
  }

  String _comment() => _comments[random.nextInt(_comments.length)];

  List<String Function()> _allTemplates() {
    return [
      _tplMathLoop,
      _tplStringBuffer,
      _tplMapConfig,
      _tplListFilter,
      _tplDateDiff,
      _tplTryParse,
      _tplRegex,
      _tplSetOps,
      _tplBitwise,
      _tplSwitchLike,
      _tplIterableFold,
      _tplDurationMath,
      _tplStringSplit,
      _tplWhereFirst,
    ];
  }

  String _tplMathLoop() {
    final sum = _var('sum');
    final limit = random.nextInt(12) + 3;
    final mul = random.nextInt(7) + 2;
    return '''
$_indent// ${_comment()}
$_indent int $sum = ${random.nextInt(50)};
$_indent for (int i = 0; i < $limit; i++) {
$_indent   $sum += (i * $mul) ^ ${random.nextInt(256)};
$_indent   if (i.isEven) $sum = ($sum * 1.37).round();
$_indent }
$_indent assert($sum >= 0 || $sum < 0);''';
  }

  String _tplStringBuffer() {
    final sb = _var('sb');
    final res = _var('res');
    final rounds = random.nextInt(3) + 2;
    return '''
$_indent// ${_comment()}
$_indent final $sb = StringBuffer('node_${random.nextInt(500)}');
$_indent for (var i = 0; i < $rounds; i++) {
$_indent   $sb.write('_\${i}_${random.nextInt(99)}');
$_indent }
$_indent final $res = $sb.toString();
$_indent if ($res.length > ${random.nextInt(80) + 40}) {
$_indent   $sb.clear();
$_indent }''';
  }

  String _tplMapConfig() {
    final map = _var('map');
    final a = random.nextInt(100);
    final b = random.nextInt(100) + 10;
    return '''
$_indent// ${_comment()}
$_indent final $map = <String, int>{'seed': $a, 'cap': $b};
$_indent $map['flag'] = ($map['seed']! > $map['cap']!) ? 1 : 0;
$_indent $map.removeWhere((k, v) => k.startsWith('z'));''';
  }

  String _tplListFilter() {
    final list = _var('list');
    final n1 = random.nextInt(200);
    final n2 = random.nextInt(200);
    final threshold = random.nextInt(20) + 5;
    return '''
$_indent// ${_comment()}
$_indent var $list = [$n1, $n2, ${random.nextInt(100)}, ${random.nextInt(100)}];
$_indent $list = $list.where((e) => e > $threshold).map((e) => e + 1).toList();
$_indent if ($list.isNotEmpty) $list.sort();''';
  }

  String _tplDateDiff() {
    final now = _var('now');
    final target = _var('target');
    final diff = _var('diff');
    final hours = random.nextInt(48) + 1;
    return '''
$_indent// ${_comment()}
$_indent final $now = DateTime.now();
$_indent final $target = $now.add(Duration(hours: $hours, minutes: ${random.nextInt(59)}));
$_indent final $diff = $target.difference($now).inSeconds;
$_indent if ($diff < 0) assert(false, 'unreachable');''';
  }

  String _tplTryParse() {
    final input = _var('input');
    final out = _var('out');
    return '''
$_indent// ${_comment()}
$_indent const $input = 'raw_${random.nextInt(999)}';
$_indent var $out = 0;
$_indent try {
$_indent   $out = int.parse($input);
$_indent } on FormatException {
$_indent   $out = ${random.nextInt(10) - 5};
$_indent }''';
  }

  String _tplRegex() {
    final reg = _var('reg');
    final sample = _var('sample');
    final ok = _var('ok');
    return '''
$_indent// ${_comment()}
$_indent final $reg = RegExp(r'[A-Za-z]+\\d+');
$_indent final $sample = 'id${random.nextInt(1000)}X';
$_indent final $ok = $reg.hasMatch($sample);
$_indent if (!$ok && $sample.isEmpty) assert(false);''';
  }

  String _tplSetOps() {
    final set = _var('set');
    return '''
$_indent// ${_comment()}
$_indent final $set = <String>{'k${random.nextInt(9)}', 'k${random.nextInt(9)}'};
$_indent $set.addAll(['p${random.nextInt(99)}', 'p${random.nextInt(99)}']);
$_indent if ($set.length > ${random.nextInt(5) + 10}) $set.clear();''';
  }

  String _tplBitwise() {
    final acc = _var('acc');
    final mask = random.nextInt(255) + 1;
    return '''
$_indent// ${_comment()}
$_indent var $acc = ${random.nextInt(1000)};
$_indent $acc = ($acc << ${random.nextInt(3) + 1}) & $mask;
$_indent $acc ^= ${random.nextInt(512)};
$_indent $acc = $acc.abs();''';
  }

  String _tplSwitchLike() {
    final code = _var('code');
    final branch = random.nextInt(4);
    return '''
$_indent// ${_comment()}
$_indent final $code = ${random.nextInt(100)};
$_indent if ($code % 4 == $branch) {
$_indent   assert($code >= 0);
$_indent } else if ($code.isNegative) {
$_indent   assert(false);
$_indent }''';
  }

  String _tplIterableFold() {
    final data = _var('data');
    final fold = _var('fold');
    return '''
$_indent// ${_comment()}
$_indent final $data = List.generate(${random.nextInt(6) + 3}, (i) => i + ${random.nextInt(5)});
$_indent final $fold = $data.fold<int>(0, (p, e) => p + e);
$_indent if ($fold == -1) assert(false);''';
  }

  String _tplDurationMath() {
    final d = _var('dur');
    final ms = random.nextInt(900) + 100;
    return '''
$_indent// ${_comment()}
$_indent var $d = Duration(milliseconds: $ms);
$_indent $d += Duration(microseconds: ${random.nextInt(9999)});
$_indent if ($d.inMicroseconds <= 0) $d = Duration.zero;''';
  }

  String _tplStringSplit() {
    final raw = _var('raw');
    final parts = _var('parts');
    return '''
$_indent// ${_comment()}
$_indent const $raw = 'a.b.c.d.e';
$_indent final $parts = $raw.split('.').where((e) => e.isNotEmpty).toList();
$_indent if ($parts.length < ${random.nextInt(3) + 1}) assert(false);''';
  }

  String _tplWhereFirst() {
    final src = _var('src');
    final hit = _var('hit');
    return '''
$_indent// ${_comment()}
$_indent final $src = [${random.nextInt(50)}, ${random.nextInt(50)}, ${random.nextInt(50)}];
$_indent final $hit = $src.cast<int?>().firstWhere((e) => (e ?? 0) > ${random.nextInt(10)}, orElse: () => null);
$_indent if ($hit == null && $src.isEmpty) assert(false);''';
  }
}

// ---------------------------------------------------------------------------
// 注入器
// ---------------------------------------------------------------------------

class ObfuscationInjector {
  ObfuscationInjector({
    required this.config,
    required this.useCache,
    required this.dryRun,
  }) : _junkGenerator = JunkCodeGenerator(
          varPrefix: config.varPrefix,
          cachePath: config.garbageCodeCachePath,
          useCache: useCache,
        );

  final ObfuscationConfig config;
  final bool useCache;
  final bool dryRun;
  final JunkCodeGenerator _junkGenerator;

  int totalFiles = 0;
  int modifiedFiles = 0;
  int injectedMethods = 0;

  String get _helper => config.helperClassName;
  String get _safe => config.safeMethod;
  String get _risk => config.riskMethod;

  Future<void> run(String path) async {
    final directory = Directory(path);
    if (!await directory.exists()) {
      print('❌ 目录不存在: $path');
      return;
    }

    final files = await _findDartFiles(directory);
    totalFiles = files.length;
    print('📊 扫描到 $totalFiles 个有效 Dart 文件');

    for (final file in files) {
      try {
        await _processFile(file);
      } catch (e) {
        print('⚠️ 处理文件失败 [${file.path}]: $e');
      }
    }

    if (!dryRun) _junkGenerator.persistCache();

    print('---------------------------------------------------------');
    print('✅ 混淆任务结束');
    print('📄 扫描文件: $totalFiles');
    print('📝 修改文件: $modifiedFiles');
    print('💉 注入方法: $injectedMethods');
  }

  Future<List<File>> _findDartFiles(Directory dir) async {
    final files = <File>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;

      final normalizedPath = entity.path.toLowerCase().replaceAll('\\', '/');
      if (_isFileBlocked(normalizedPath)) continue;
      if (_isFolderBlocked(normalizedPath)) continue;
      files.add(entity);
    }
    return files;
  }

  bool _isFileBlocked(String normalizedPath) {
    final name = normalizedPath.split('/').last;
    for (final pattern in config.fileBlacklist) {
      if (name.contains(pattern.toLowerCase())) return true;
    }
    return false;
  }

  bool _isFolderBlocked(String normalizedPath) {
    for (final folder in config.folderBlacklist) {
      final f = folder.toLowerCase();
      if (normalizedPath.contains('/$f/') ||
          normalizedPath.startsWith('$f/')) {
        return true;
      }
    }
    return false;
  }

  Future<void> _processFile(File file) async {
    var content = await file.readAsString();

    final isPartFile =
        RegExp(r'^part of\s+.*', multiLine: true).hasMatch(content);
    var isFileModified = false;

    if (!isPartFile &&
        !content.contains(config.targetImport) &&
        !content.contains(_helper)) {
      content = _addImport(content);
      isFileModified = true;
    }

    final excludedRanges = _scanExcludedRanges(content);

    final regex = RegExp(
      r'((?:[a-zA-Z0-9_<>?@]+\s+)+)([a-zA-Z0-9_]+)\s*\([^)]*\)\s*(?:async)?\s*\{',
      multiLine: true,
    );

    final matches = regex.allMatches(content).toList();
    if (matches.isEmpty) {
      if (isFileModified && !dryRun) await file.writeAsString(content);
      if (isFileModified) modifiedFiles++;
      return;
    }

    var hasMethodInjection = false;
    for (var i = matches.length - 1; i >= 0; i--) {
      final match = matches[i];
      final fullMatch = match.group(0)!;
      final returnTypeStr = match.group(1)!.trim();
      final methodName = match.group(2)!.trim();
      final matchStart = match.start;
      final bodyStart = match.end - 1;

      if (_isLineCommentStrict(content, bodyStart)) continue;
      if (_isExcluded(bodyStart, excludedRanges)) continue;
      if (_isExcluded(matchStart, excludedRanges)) continue;
      if (returnTypeStr.contains(':')) continue;
      if (_isFollowedByColon(content, match.end)) continue;
      if (_isPrecededByColon(content, matchStart)) continue;
      if (config.methodBlacklist.contains(methodName) ||
          fullMatch.contains('abstract')) {
        continue;
      }
      if (_isInEnumDefinition(content, matchStart)) continue;

      final bodyEnd = _findClosingBrace(content, bodyStart);
      if (bodyEnd == -1) continue;

      final bodyContent = content.substring(bodyStart + 1, bodyEnd - 1);
      if (bodyContent.contains(_helper)) continue;

      final isAsync = RegExp(r'\)\s*async\s*\{').hasMatch(fullMatch);
      final className = _extractClassName(content, matchStart);
      final junkCode = _junkGenerator.generate(className, methodName);

      final canBeWrapped = returnTypeStr.startsWith('void') ||
          returnTypeStr.startsWith('Future<void>') ||
          returnTypeStr == 'set' ||
          returnTypeStr == 'dynamic' ||
          returnTypeStr.startsWith('Future<dynamic>');

      late final String obfuscatedBody;
      if (canBeWrapped) {
        var elseReturn = '';
        if (returnTypeStr.startsWith('Future') && !isAsync) {
          elseReturn = '\n      return Future.value(null);';
        }
        obfuscatedBody = '\n'
            '    if ($_helper.$_safe()) {\n'
            '      $bodyContent\n'
            '    } else {\n'
            '      $junkCode$elseReturn\n'
            '    }\n';
      } else {
        obfuscatedBody = '\n'
            '    if ($_helper.$_risk()) {\n'
            '      $junkCode\n'
            '    }\n'
            '$bodyContent';
      }

      content =
          content.replaceRange(bodyStart + 1, bodyEnd - 1, obfuscatedBody);
      hasMethodInjection = true;
      injectedMethods++;
      print('  💉 [${file.path.split('/').last}] 注入: $methodName');
    }

    if ((isFileModified || hasMethodInjection) && !dryRun) {
      await file.writeAsString(content);
    }
    if (isFileModified || hasMethodInjection) modifiedFiles++;
  }

  String _addImport(String content) {
    final importRegex = RegExp(r'''import\s+['"].+;''');
    final matches = importRegex.allMatches(content);
    if (matches.isNotEmpty) {
      final lastMatch = matches.last;
      return content.replaceRange(
        lastMatch.end,
        lastMatch.end,
        '\n${config.targetImport}',
      );
    }
    final libraryRegex = RegExp(r'library\s+.+;');
    final libMatch = libraryRegex.firstMatch(content);
    if (libMatch != null) {
      return content.replaceRange(
        libMatch.end,
        libMatch.end,
        '\n\n${config.targetImport}',
      );
    }
    return '${config.targetImport}\n\n$content';
  }

  String _extractClassName(String content, int methodPosition) {
    final contentBeforeMethod = content.substring(0, methodPosition);
    final classPattern = RegExp(
      r'(?:class|mixin|extension(?:\s+on\s+\w+)?)\s+([A-Za-z0-9_]+)',
      multiLine: true,
    );
    final matches = classPattern.allMatches(contentBeforeMethod).toList();
    if (matches.isEmpty) return 'Global';
    return matches.last.group(1)!;
  }

  bool _isExcluded(int pos, List<_Range> ranges) {
    for (final range in ranges) {
      if (pos >= range.start && pos < range.end) return true;
    }
    return false;
  }

  bool _isLineCommentStrict(String content, int position) {
    var lineStart = content.lastIndexOf('\n', position);
    if (lineStart == -1) lineStart = 0;
    var lineEnd = content.indexOf('\n', position);
    if (lineEnd == -1) lineEnd = content.length;
    return content.substring(lineStart, lineEnd).trim().startsWith('//');
  }

  bool _isFollowedByColon(String content, int matchEnd) {
    for (var i = matchEnd; i < content.length; i++) {
      final char = content[i];
      if (char.trim().isEmpty) continue;
      return char == ':';
    }
    return false;
  }

  bool _isPrecededByColon(String content, int matchStart) {
    for (var i = matchStart - 1; i >= 0; i--) {
      final char = content[i];
      if (char.trim().isEmpty) continue;
      return char == ':';
    }
    return false;
  }

  bool _isInEnumDefinition(String content, int position) {
    final enumMatches =
        RegExp(r'enum\s+[A-Za-z0-9_]+\s*\{').allMatches(content);
    for (final match in enumMatches) {
      if (match.start > position) break;
      final enumEnd = _findClosingBrace(content, match.end - 1);
      if (position > match.start && position < enumEnd) return true;
    }
    return false;
  }

  List<_Range> _scanExcludedRanges(String content) {
    final ranges = <_Range>[];
    var inSingleQuote = false;
    var inDoubleQuote = false;
    var inTripleSingle = false;
    var inTripleDouble = false;
    var inLineComment = false;
    var inBlockComment = false;
    var startIndex = -1;

    for (var i = 0; i < content.length; i++) {
      final char = content[i];
      final nextChar = (i + 1 < content.length) ? content[i + 1] : '';
      final next2Chars =
          (i + 2 < content.length) ? content.substring(i, i + 3) : '';

      final inString =
          inSingleQuote || inDoubleQuote || inTripleSingle || inTripleDouble;

      if (!inString) {
        if (!inLineComment && !inBlockComment) {
          if (char == '/' && nextChar == '/') {
            inLineComment = true;
            startIndex = i;
            i++;
            continue;
          }
          if (char == '/' && nextChar == '*') {
            inBlockComment = true;
            startIndex = i;
            i++;
            continue;
          }
        } else if (inLineComment && (char == '\n' || char == '\r')) {
          inLineComment = false;
          ranges.add(_Range(startIndex, i));
        } else if (inBlockComment && char == '*' && nextChar == '/') {
          inBlockComment = false;
          ranges.add(_Range(startIndex, i + 2));
          i++;
          continue;
        }
      }

      if (inLineComment || inBlockComment) continue;
      if (char == '\\' && inString) {
        i++;
        continue;
      }

      if (next2Chars == "'''") {
        if (!inTripleDouble && !inSingleQuote && !inDoubleQuote) {
          if (!inTripleSingle) {
            startIndex = i;
            inTripleSingle = true;
          } else {
            inTripleSingle = false;
            ranges.add(_Range(startIndex, i + 3));
          }
          i += 2;
          continue;
        }
      }
      if (next2Chars == '"""') {
        if (!inTripleSingle && !inSingleQuote && !inDoubleQuote) {
          if (!inTripleDouble) {
            startIndex = i;
            inTripleDouble = true;
          } else {
            inTripleDouble = false;
            ranges.add(_Range(startIndex, i + 3));
          }
          i += 2;
          continue;
        }
      }
      if (inTripleSingle || inTripleDouble) continue;

      if (char == "'" && !inDoubleQuote) {
        if (!inSingleQuote) {
          startIndex = i;
          inSingleQuote = true;
        } else {
          inSingleQuote = false;
          ranges.add(_Range(startIndex, i + 1));
        }
        continue;
      }
      if (char == '"' && !inSingleQuote) {
        if (!inDoubleQuote) {
          startIndex = i;
          inDoubleQuote = true;
        } else {
          inDoubleQuote = false;
          ranges.add(_Range(startIndex, i + 1));
        }
        continue;
      }
    }

    if (inLineComment) ranges.add(_Range(startIndex, content.length));
    return ranges;
  }

  int _findClosingBrace(String content, int openIndex) {
    var stack = 0;
    var inSingleQuote = false;
    var inDoubleQuote = false;
    var inTripleSingle = false;
    var inTripleDouble = false;
    var inLineComment = false;
    var inBlockComment = false;

    for (var i = openIndex; i < content.length; i++) {
      final char = content[i];
      final nextChar = (i + 1 < content.length) ? content[i + 1] : '';
      final next2Chars =
          (i + 2 < content.length) ? content.substring(i, i + 3) : '';

      final inString =
          inSingleQuote || inDoubleQuote || inTripleSingle || inTripleDouble;

      if (!inString) {
        if (!inLineComment && !inBlockComment) {
          if (char == '/' && nextChar == '/') {
            inLineComment = true;
            i++;
            continue;
          }
          if (char == '/' && nextChar == '*') {
            inBlockComment = true;
            i++;
            continue;
          }
        } else if (inLineComment && (char == '\n' || char == '\r')) {
          inLineComment = false;
        } else if (inBlockComment && char == '*' && nextChar == '/') {
          inBlockComment = false;
          i++;
          continue;
        }
      }
      if (inLineComment || inBlockComment) continue;

      if (char == '\\' && inString) {
        i++;
        continue;
      }
      if (next2Chars == "'''") {
        if (!inTripleDouble && !inSingleQuote && !inDoubleQuote) {
          inTripleSingle = !inTripleSingle;
          i += 2;
          continue;
        }
      }
      if (next2Chars == '"""') {
        if (!inTripleSingle && !inSingleQuote && !inDoubleQuote) {
          inTripleDouble = !inTripleDouble;
          i += 2;
          continue;
        }
      }
      if (inTripleSingle || inTripleDouble) continue;

      if (char == "'" && !inDoubleQuote) {
        inSingleQuote = !inSingleQuote;
        continue;
      }
      if (char == '"' && !inSingleQuote) {
        inDoubleQuote = !inDoubleQuote;
        continue;
      }
      if (inSingleQuote || inDoubleQuote) continue;

      if (char == '{') {
        stack++;
      } else if (char == '}') {
        stack--;
        if (stack == 0) return i + 1;
      }
    }
    return -1;
  }
}

class _Range {
  final int start;
  final int end;
  _Range(this.start, this.end);
}
