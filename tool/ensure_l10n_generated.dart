import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:yaml/yaml.dart';

import 'merge_pending_l10n.dart';

/// 本机成功生成凭据与产物一起被 Git 忽略，不能由团队源文件清单代替。
class L10nGenerationState {
  L10nGenerationState(this.root);

  final Directory root;
  File get stamp =>
      File('${root.path}/lib/l10n/generated/.generation_state.json');

  List<File> get arbFiles => Directory('${root.path}/lib/l10n')
      .listSync()
      .whereType<File>()
      .where((file) => RegExp(r'/intl_.*\.arb$').hasMatch(file.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  String _hash(File file) => sha256.convert(file.readAsBytesSync()).toString();

  // 只跟踪生成器实际使用的工具链；不把 SDK 的网络/缓存等运行时依赖算进来。
  // 此列表对应 lokalise generator 的导入，升级生成器时需同步检查。
  static const _generatorPackages = {
    'dart_style', 'intl', 'intl_translation', 'yaml', 'path', 'petitparser', 'logger',
  };

  Object? _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return {for (final key in keys) key: _canonical(value[key])};
    }
    if (value is List) return value.map(_canonical).toList();
    return value;
  }

  String _valueHash(Object? value) =>
      sha256.convert(utf8.encode(jsonEncode(_canonical(value)))).toString();

  Map _readYamlMap(String path) {
    try {
      final value = loadYaml(File('${root.path}/$path').readAsStringSync());
      if (value is! Map) throw FormatException('配置必须为 YAML 映射：$path');
      return value;
    } on YamlException {
      // 解析器默认异常包含原文片段；依赖来源可能带凭据，只报告文件名。
      throw FormatException('无法解析配置：$path');
    }
  }

  // pub 提供解析后的依赖图；只沿生成工具链的依赖展开，覆盖 analyzer 等间接依赖。
  Map<String, String> _generatorInputs() {
    final graphFile = File('${root.path}/.dart_tool/package_graph.json');
    if (!graphFile.existsSync()) {
      throw StateError('缺少依赖图，请先执行 fvm flutter pub get');
    }
    final graph = jsonDecode(graphFile.readAsStringSync()) as Map;
    final packages = {for (final package in graph['packages'] as List)
      (package as Map)['name'] as String: package};
    final relevant = <String>{'lokalise_flutter_sdk'};
    final pending = _generatorPackages.toList();
    while (pending.isNotEmpty) {
      final name = pending.removeLast();
      if (!relevant.add(name)) continue;
      final dependencies = packages[name]?['dependencies'] as List? ?? [];
      pending.addAll(dependencies.cast<String>());
    }
    final names = relevant.toList()..sort();
    final pubspec = _readYamlMap('pubspec.yaml');
    final lock = _readYamlMap('pubspec.lock');
    final overridesFile = File('${root.path}/pubspec_overrides.yaml');
    final overrides = overridesFile.existsSync()
        ? _readYamlMap('pubspec_overrides.yaml') : null;
    final result = <String, String>{};
    for (final name in names) {
      // dependency 的 direct/transitive 标签不影响生成结果；版本和来源仍必须匹配。
      final locked = lock['packages']?[name] as Map?;
      result['generator.lock/$name'] = _valueHash(locked == null ? null : {
        for (final key in ['version', 'source', 'description']) key: locked[key],
      });
      result['generator.declaration/$name'] = _valueHash({
        for (final key in ['dependencies', 'dev_dependencies', 'dependency_overrides'])
          key: pubspec[key]?[name],
        'local_override': overrides?['dependency_overrides']?[name],
      });
    }
    return result;
  }

  // 文案、实际生成工具链、配置、SDK 和脚本变化才使缓存失效。
  Map<String, String> inputs() {
    final files = <String, String>{};
    for (final file in arbFiles) {
      files[file.path.substring(root.path.length + 1)] = _hash(file);
    }
    if (files.isEmpty) throw StateError('No localization ARB files found');
    for (final path in [
      '.fvmrc',
      'lok-l10n.yaml',
      'lib/l10n/lok-l10n.yaml',
      'tool/ensure_l10n_generated.dart',
      'tool/generate_l10n_manifest.dart',
      'tool/merge_pending_l10n.dart',
      'lib/l10n/pending_lokalise.json',
    ]) {
      final file = File('${root.path}/$path');
      files[path] = file.existsSync() ? _hash(file) : 'missing';
    }
    files.addAll(_generatorInputs());
    files['dartVersion'] = Platform.version;
    return files;
  }

  Map<String, String> outputs() {
    final directory = Directory('${root.path}/lib/l10n/generated');
    final required = <String>[
      'l10n.dart',
      'intl/messages_all.dart',
      'intl/messages_all_locales.dart',
      for (final arb in arbFiles)
        'intl/messages_${arb.uri.pathSegments.last.substring(5).replaceFirst('.arb', '')}.dart',
    ];
    for (final path in required) {
      final file = File('${directory.path}/$path');
      if (!file.existsSync() || file.lengthSync() == 0) {
        throw StateError('Missing localization output: $path');
      }
    }
    final files = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    return {
      for (final file in files)
        file.path.substring(directory.path.length + 1): _hash(file),
    };
  }

  /// 只显示变化项名称，不打印源文件内容、配置值或依赖来源中的敏感信息。
  List<String> staleReasons() {
    if (!stamp.existsSync()) return ['缺少本机生成凭据（首次生成或生成目录被清理）'];
    try {
      final saved = jsonDecode(stamp.readAsStringSync());
      if (saved is! Map || saved['schemaVersion'] != 2) {
        return ['缓存规则已更新，需要重新生成一次'];
      }
      final reasons = <String>[];
      for (final entry in {'inputs': inputs(), 'outputs': outputs()}.entries) {
        final previous = saved[entry.key];
        if (previous is! Map) return ['本机生成凭据格式损坏'];
        final names = {...previous.keys.cast<String>(), ...entry.value.keys}.toList()..sort();
        for (final name in names) {
          if (previous[name] != entry.value[name]) {
            reasons.add('${entry.key == 'inputs' ? '输入变化' : '产物变化'}：$name');
          }
        }
      }
      return reasons;
    } on FileSystemException {
      return ['输入、产物或本机生成凭据缺失/不可读'];
    } on FormatException {
      return ['本机生成凭据或依赖配置格式损坏'];
    } on StateError catch (error) {
      return [error.message.toString()];
    } on TypeError {
      return ['本机生成凭据或依赖配置结构不正确'];
    }
  }

  bool isCurrent() => staleReasons().isEmpty;

  /// 生成前失效旧凭据，失败或输入中途改变时不认证部分产物。
  Future<bool> ensure(Future<void> Function() generate,
      {bool force = false}) async {
    if (!force && isCurrent()) return false;
    if (stamp.existsSync()) stamp.deleteSync();
    final before = inputs();
    await generate();
    if (jsonEncode(before) != jsonEncode(inputs())) {
      throw StateError('Localization inputs changed during generation; retry');
    }
    final encoded = jsonEncode({
      'schemaVersion': 2,
      'inputs': before,
      'outputs': outputs(),
    });
    final temporary = File('${stamp.path}.tmp');
    temporary.writeAsStringSync(encoded, flush: true);
    temporary.renameSync(stamp.path);
    return true;
  }
}

Future<void> main(List<String> arguments) async {
  final state = L10nGenerationState(Directory.current);
  try {
    if (arguments.contains('--check')) {
      final reasons = state.staleReasons();
      for (final reason in reasons) {
        stdout.writeln('本地化重新生成原因：$reason');
      }
      exitCode = reasons.isEmpty ? 0 : 1;
      return;
    }
    // 生成前先灌入 pending key，避免只改 pending 文件时仍使用旧 ARB 产物。
    PendingL10nMerger(Directory.current).merge();
    final initialReasons = state.staleReasons();
    final generated = await state.ensure(() async {
      final reasons = arguments.contains('--force')
          ? ['显式指定 --force'] : initialReasons;
      for (final reason in reasons) {
        stdout.writeln('本地化重新生成原因：$reason');
      }
      stdout.writeln('本地化生成文件缺失或已过期，开始生成。');
      // 只有生成器及源文件清单都成功更新后，才保存本机成功凭据。
      for (final target in [
        'lokalise_flutter_sdk:gen-lok-l10n',
        'tool/generate_l10n_manifest.dart',
      ]) {
        final process = await Process.start(
          Platform.resolvedExecutable,
          ['run', target],
          mode: ProcessStartMode.inheritStdio,
        );
        final result = await process.exitCode;
        if (result != 0) {
          throw StateError('Localization step failed: $target ($result)');
        }
      }
    }, force: arguments.contains('--force'));
    stdout.writeln(generated ? '本地化生成完成。' : '本地化生成文件已是最新，跳过生成。');
  } catch (error) {
    stderr.writeln('本地化检查或生成失败：$error');
    exitCode = 1;
  }
}
