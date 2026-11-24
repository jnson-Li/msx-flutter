import 'dart:convert';
import 'dart:io';

/// 从本地 ARB 生成个人中心协议，登录弹窗也读取同一组 auth_* 文案。
/// 运行：fvm dart run tool/generate_agreement_data.dart
/// 不在这里维护译文，避免两个入口各保存一份正文而发生遗漏或过期。
String generateAgreementData(Directory root) {
  final files = Directory('${root.path}/lib/l10n')
      .listSync()
      .whereType<File>()
      .where((file) => RegExp(r'/intl_.+\.arb$').hasMatch(file.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final resources = <String, Map<String, dynamic>>{};
  for (final file in files) {
    final locale =
        file.uri.pathSegments.last.substring(5).replaceFirst('.arb', '');
    resources[locale == 'zh_CN' ? 'zh' : locale] =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }
  if (!resources.containsKey('en')) {
    throw const FormatException('协议必须提供英文回退资源');
  }
  String literal(String value) => jsonEncode(value).replaceAll(r'$', r'\$');
  final output = StringBuffer('''// GENERATED CODE - DO NOT MODIFY BY HAND.
// 来源：lib/l10n/intl_*.arb 的 auth_terms_* 和 auth_privacy_*。
// 更新 ARB 后运行 fvm dart run tool/generate_agreement_data.dart。
library;

import 'msx_agreement_model.dart';
export 'msx_agreement_model.dart';

''');
  for (final kind in ['terms', 'privacy']) {
    final name =
        kind == 'terms' ? 'msxUserAgreementData' : 'msxPrivacyProtectionData';
    output.writeln('const Map<String, List<MSXAgreementSection>> $name = {');
    for (final entry in resources.entries) {
      final strings = entry.value;
      // Translations that are still identical to English use the existing fallback.
      final english = resources['en']!;
      if (entry.key != 'en' &&
          ['title', 'updated', 'headings', 'body'].every((field) {
            final key = 'auth_${kind}_$field';
            return strings[key] == english[key];
          })) {
        continue;
      }
      String field(String key) {
        final value = strings['auth_${kind}_$key'];
        if (value is! String || value.trim().isEmpty) {
          throw FormatException('${entry.key}: auth_${kind}_$key 缺失');
        }
        return value;
      }

      // 按完整段落识别章节，正文开头的运营主体保留为主标题下的说明。
      // 缺标题、重复或顺序错误应使生成失败，防止输出截断但仍可编译的协议。
      final headings = field('headings').split('\n');
      final paragraphs = field('body').split('\n\n');
      final positions = headings.map(paragraphs.indexOf).toList();
      for (var i = 0; i < positions.length; i++) {
        if (positions[i] < 0 ||
            (i > 0 && positions[i] <= positions[i - 1]) ||
            paragraphs.where((text) => text == headings[i]).length != 1) {
          throw FormatException('${entry.key}: 章节缺失、重复或顺序错误 ${headings[i]}');
        }
      }
      output.writeln('${literal(entry.key)}: [');
      output.writeln('MSXAgreementSection(isMainTitle: true,');
      output.writeln('mainTitle: ${literal(field('title'))},');
      output.writeln('updateTime: ${literal(field('updated'))},');
      if (positions.first > 0) {
        output.writeln(
            'subTitle: ${literal(paragraphs.take(positions.first).join('\n\n'))},');
      }
      output.writeln('),');
      for (var i = 0; i < headings.length; i++) {
        final end =
            i + 1 < headings.length ? positions[i + 1] : paragraphs.length;
        final content = paragraphs.sublist(positions[i] + 1, end);
        if (content.isEmpty || content.any((text) => text.trim().isEmpty)) {
          throw FormatException('${entry.key}: 章节正文为空 ${headings[i]}');
        }
        output.writeln(
            'MSXAgreementSection(title: ${literal(headings[i])}, content: [');
        for (final paragraph in content) {
          output.writeln('${literal(paragraph)},');
        }
        output.writeln(']),');
      }
      output.writeln('],');
    }
    output.writeln('};');
  }
  output.writeln('''
/// 协议类型。
enum MSXAgreementType { userAgreement, privacyProtection }

/// 简体中文兼容旧版 zh 标识；其他缺失语言统一回退英文。
List<MSXAgreementSection> agreementSectionsByLang(
  MSXAgreementType type,
  String? lang,
) {
  final data = type == MSXAgreementType.userAgreement
      ? msxUserAgreementData : msxPrivacyProtectionData;
  final key = lang == 'zh_CN' ? 'zh' : lang;
  return data[key] ?? data['en']!;
}
''');
  return output.toString();
}

void main() {
  final root = Directory.current;
  final source = generateAgreementData(root);
  final target = File(
      '${root.path}/lib/msx_biz/msx_user_center/msx_agreement/msx_agreement_data.dart');
  target.writeAsStringSync(source);
  final result =
      Process.runSync(Platform.resolvedExecutable, ['format', target.path]);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) exitCode = result.exitCode;
}
