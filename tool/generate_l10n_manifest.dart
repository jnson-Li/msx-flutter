import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// 记录团队本地化源文件状态；本机产物是否过期由独立的生成凭据检查。
///
/// 默认更新 `lib/l10n/l10n_manifest.json`；传入 `--check` 时只校验，发现
/// ARB、语言列表或生成器依赖声明变化会返回非零退出码，供 CI 使用。
void main(List<String> arguments) {
  final checkOnly = arguments.contains('--check');
  final root = Directory.current;
  final l10nDirectory = Directory('${root.path}/lib/l10n');
  final manifestFile = File('${l10nDirectory.path}/l10n_manifest.json');

  if (!l10nDirectory.existsSync()) {
    stderr.writeln('Missing localization directory: ${l10nDirectory.path}');
    exitCode = 1;
    return;
  }

  final arbFiles = l10nDirectory
      .listSync()
      .whereType<File>()
      .where((file) => RegExp(r'intl_.*\.arb$').hasMatch(file.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  final files = <String, String>{};
  for (final file in arbFiles) {
    final relativePath = file.path.substring(root.path.length + 1);
    files[relativePath] = sha256.convert(file.readAsBytesSync()).toString();
  }

  final pubspec = File('${root.path}/pubspec.yaml').readAsStringSync();
  final generatorMatch = RegExp(
    r'^\s*lokalise_flutter_sdk:\s*([^\s]+)',
    multiLine: true,
  ).firstMatch(pubspec);
  final generatorVersion = generatorMatch?.group(1) ?? 'unknown';
  final manifest = <String, Object>{
    'schemaVersion': 1,
    'generator': 'lokalise_flutter_sdk',
    'generatorVersion': generatorVersion,
    'arbFiles': files,
  };
  final encodedManifest = const JsonEncoder.withIndent('  ').convert(manifest);
  final expected = '$encodedManifest\n';

  if (checkOnly) {
    if (!manifestFile.existsSync() ||
        manifestFile.readAsStringSync() != expected) {
      stderr.writeln(
        'Localization manifest is stale. Run '
        '`fvm dart run tool/generate_l10n_manifest.dart` after generating l10n.',
      );
      exitCode = 1;
    }
    return;
  }

  manifestFile.writeAsStringSync(expected);
  stdout.writeln('Updated ${manifestFile.path}');
}
