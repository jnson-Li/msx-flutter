import 'dart:convert';
import 'dart:io';

/// 把 `lib/l10n/pending_lokalise.json` 中尚未上 Lokalise 的 key 写入各语言 ARB。
///
/// 只做外科插入/更新，避免整文件 jsonEncode 造成上万行无关 diff。
/// 下载 Lokalise 之后再跑一遍，可避免网站没有的 key 被覆盖。
class PendingL10nMerger {
  PendingL10nMerger(this.root);

  final Directory root;

  static final _validKey = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

  File get pendingFile => File('${root.path}/lib/l10n/pending_lokalise.json');

  Map<String, File> arbFilesByLocale() {
    final directory = Directory('${root.path}/lib/l10n');
    if (!directory.existsSync()) {
      throw StateError('Missing localization directory: ${directory.path}');
    }
    final files = <String, File>{};
    for (final file in directory.listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last;
      final match = RegExp(r'^intl_(.+)\.arb$').firstMatch(name);
      if (match != null) {
        files[match.group(1)!] = file;
      }
    }
    if (files.isEmpty) {
      throw StateError('No intl_*.arb files found in ${directory.path}');
    }
    return files;
  }

  PendingL10nDocument loadPending() {
    if (!pendingFile.existsSync()) {
      throw StateError('Missing ${pendingFile.path}');
    }
    final decoded = jsonDecode(pendingFile.readAsStringSync());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('pending_lokalise.json 必须是 JSON 对象');
    }
    final rawKeys = decoded['keys'];
    if (rawKeys == null) {
      return const PendingL10nDocument({});
    }
    if (rawKeys is! Map) {
      throw const FormatException('pending_lokalise.json 的 keys 必须是对象');
    }
    final keys = <String, Map<String, String>>{};
    for (final entry in rawKeys.entries) {
      final key = entry.key.toString();
      if (!_validKey.hasMatch(key)) {
        throw FormatException('非法 pending key: $key');
      }
      final value = entry.value;
      if (value is! Map) {
        throw FormatException('pending key $key 必须是各语言译文对象');
      }
      final translations = <String, String>{};
      for (final localeEntry in value.entries) {
        final locale = localeEntry.key.toString();
        if (locale.startsWith('_')) {
          continue;
        }
        translations[locale] = localeEntry.value.toString();
      }
      if (translations.isEmpty) {
        throw FormatException('pending key $key 没有可用译文');
      }
      keys[key] = translations;
    }
    return PendingL10nDocument(keys);
  }

  void _log(
      void Function(String message)? log, IOSink fallback, String message) {
    if (log != null) {
      log(message);
    } else {
      fallback.writeln(message);
    }
  }

  /// 将 pending key 写入 ARB，返回实际改写的文件数。
  int merge({void Function(String message)? log}) {
    final pending = loadPending();
    if (pending.keys.isEmpty) {
      _log(log, stdout, 'pending_lokalise.json 没有待合并 key。');
      return 0;
    }
    final arbs = arbFilesByLocale();
    var changedFiles = 0;
    for (final localeEntry in arbs.entries) {
      final locale = localeEntry.key;
      final file = localeEntry.value;
      var content = file.readAsStringSync();
      final decoded = jsonDecode(content);
      if (decoded is! Map) {
        throw FormatException('${file.path} 不是 JSON 对象');
      }
      final json = Map<String, dynamic>.from(decoded);
      var changed = false;
      final sortedKeys = pending.keys.keys.toList()..sort();
      for (final key in sortedKeys) {
        final value = pending.valueFor(key, locale);
        final result = upsertArbString(
          content: content,
          existing: json,
          key: key,
          value: value,
        );
        if (result.changed) {
          content = result.content;
          json[key] = value;
          changed = true;
        }
      }
      if (changed) {
        file.writeAsStringSync(content);
        changedFiles++;
        _log(
          log,
          stdout,
          '已合并 pending key 到 ${file.path.substring(root.path.length + 1)}',
        );
      }
    }
    if (changedFiles == 0) {
      _log(log, stdout, '各语言 ARB 已包含全部 pending key，无需改写。');
    }
    return changedFiles;
  }

  bool check({void Function(String message)? log}) {
    final pending = loadPending();
    final arbs = arbFilesByLocale();
    var ok = true;
    for (final keyEntry in pending.keys.entries) {
      final key = keyEntry.key;
      for (final localeEntry in arbs.entries) {
        final locale = localeEntry.key;
        final expected = pending.valueFor(key, locale);
        final decoded = jsonDecode(localeEntry.value.readAsStringSync());
        if (decoded is! Map || decoded[key] != expected) {
          _log(
            log,
            stderr,
            'pending key 未合并: $key / $locale（期望 ${jsonEncode(expected)}）',
          );
          ok = false;
        }
      }
    }
    if (ok) {
      _log(log, stdout, 'pending key 已全部写入 ${arbs.length} 个 ARB。');
    }
    return ok;
  }

  void list({void Function(String message)? log}) {
    final pending = loadPending();
    if (pending.keys.isEmpty) {
      _log(log, stdout, '没有待上传 Lokalise 的 key。');
      return;
    }
    _log(log, stdout, '待上传 Lokalise 的 key（${pending.keys.length}）：');
    for (final key in pending.keys.keys) {
      _log(log, stdout, '- $key');
      final translations = pending.keys[key]!;
      for (final locale in translations.keys.toList()..sort()) {
        _log(log, stdout, '    $locale: ${translations[locale]}');
      }
    }
  }
}

class PendingL10nDocument {
  const PendingL10nDocument(this.keys);

  final Map<String, Map<String, String>> keys;

  String valueFor(String key, String locale) {
    final translations = keys[key]!;
    final exact = translations[locale];
    if (exact != null && exact.isNotEmpty) {
      return exact;
    }
    final fallback = translations['en'] ?? translations['zh_CN'];
    if (fallback == null || fallback.isEmpty) {
      throw StateError('pending key $key 缺少 $locale / en / zh_CN 译文');
    }
    return fallback;
  }
}

class ArbUpsertResult {
  const ArbUpsertResult({required this.content, required this.changed});

  final String content;
  final bool changed;
}

/// 在保持原文件其余内容不变的前提下插入或更新一个字符串 key。
ArbUpsertResult upsertArbString({
  required String content,
  required Map<String, dynamic> existing,
  required String key,
  required String value,
}) {
  if (existing[key] == value) {
    return ArbUpsertResult(content: content, changed: false);
  }
  if (existing.containsKey(key)) {
    return ArbUpsertResult(
      content: _replaceArbString(content, key, value),
      changed: true,
    );
  }
  return ArbUpsertResult(
    content: _insertArbString(content, existing, key, value),
    changed: true,
  );
}

String _replaceArbString(String content, String key, String value) {
  final match = RegExp(
    '^(\\s*"${RegExp.escape(key)}":\\s*)(.*)\$',
    multiLine: true,
  ).firstMatch(content);
  if (match == null) {
    throw StateError('ARB 文本中找不到 key: $key');
  }
  final rest = match.group(2)!.trimRight();
  final hasComma = rest.endsWith(',');
  final jsonValue = hasComma ? rest.substring(0, rest.length - 1) : rest;
  if (!jsonValue.trimLeft().startsWith('"')) {
    throw StateError('ARB key $key 当前不是字符串值，拒绝覆盖');
  }
  jsonDecode(jsonValue);
  return content.replaceRange(
    match.start,
    match.end,
    '${match.group(1)}${jsonEncode(value)}${hasComma ? ',' : ''}',
  );
}

String _insertArbString(
  String content,
  Map<String, dynamic> existing,
  String key,
  String value,
) {
  final neighbors =
      existing.keys.where((item) => !item.startsWith('@')).toList()..sort();
  String? nextKey;
  for (final item in neighbors) {
    if (item.compareTo(key) > 0) {
      nextKey = item;
      break;
    }
  }
  final entry = '    ${jsonEncode(key)}: ${jsonEncode(value)},\n';
  if (nextKey != null) {
    final nextMatch = RegExp(
      '^\\s*"${RegExp.escape(nextKey)}":',
      multiLine: true,
    ).firstMatch(content);
    if (nextMatch == null) {
      throw StateError('ARB 文本中找不到插入锚点: $nextKey');
    }
    return content.replaceRange(nextMatch.start, nextMatch.start, entry);
  }
  final closeIndex = content.lastIndexOf('}');
  if (closeIndex < 0) {
    throw StateError('ARB 缺少结束大括号');
  }
  final before = content.substring(0, closeIndex).trimRight();
  final comma = before.endsWith(',') ? '' : ',';
  return '$before$comma\n    ${jsonEncode(key)}: ${jsonEncode(value)}\n}';
}

void main(List<String> arguments) {
  final merger = PendingL10nMerger(Directory.current);
  try {
    if (arguments.contains('--help')) {
      stdout.writeln(
        '用法:\n'
        '  fvm dart run tool/merge_pending_l10n.dart          合并到 intl_*.arb\n'
        '  fvm dart run tool/merge_pending_l10n.dart --check  检查 ARB 是否已包含 pending\n'
        '  fvm dart run tool/merge_pending_l10n.dart --list   列出待上传 Lokalise 的 key',
      );
      return;
    }
    if (arguments.contains('--list')) {
      merger.list();
      return;
    }
    if (arguments.contains('--check')) {
      if (!merger.check()) {
        exitCode = 1;
      }
      return;
    }
    merger.merge();
  } catch (error) {
    stderr.writeln('合并 pending l10n 失败：$error');
    exitCode = 1;
  }
}
