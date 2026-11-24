import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/generate_agreement_data.dart';

void main() {
  late Directory fixture;
  late Map<String, String> strings;
  setUp(() {
    fixture = Directory.systemTemp.createTempSync('agreement-source-');
    Directory('${fixture.path}/lib/l10n').createSync(recursive: true);
    strings = {
      for (final kind in ['terms', 'privacy']) ...{
        'auth_${kind}_title': r'Policy $title',
        'auth_${kind}_updated': '2026-10-27',
        'auth_${kind}_headings': '1. First\n2. Last',
        'auth_${kind}_body':
            'Operator\n\n1. First\n\nFirst paragraph\n\n2. Last\n\nLast paragraph',
      },
    };
  });
  tearDown(() => fixture.deleteSync(recursive: true));
  void write() => File('${fixture.path}/lib/l10n/intl_en.arb')
      .writeAsStringSync(jsonEncode(strings));

  test('完整生成运营主体、章节、正文和特殊字符，未支持语言回退英文', () {
    write();
    final source = generateAgreementData(fixture);
    expect(source, contains(r'Policy \$title'));
    expect(source, contains('subTitle: "Operator"'));
    expect(source, contains('"First paragraph"'));
    expect(source, contains('"Last paragraph"'));
    expect(source, contains("return data[key] ?? data['en']!"));
  });

  test('英文副本使用回退，真正翻译的协议生成独立语言', () {
    write();
    File('${fixture.path}/lib/l10n/intl_es.arb')
        .writeAsStringSync(jsonEncode(strings));
    File('${fixture.path}/lib/l10n/intl_ja.arb')
        .writeAsStringSync(jsonEncode({...strings, 'auth_terms_title': '利用規約'}));
    final source = generateAgreementData(fixture);
    expect(source, isNot(contains('"es":')));
    expect(source, contains('"ja":'));
    expect(source, contains('利用規約'));
  });

  // 源文档损坏时必须报错，不能生成缺章节、重复章节或空正文的法律文本。
  for (final body in [
    '1. First\n\nFirst paragraph',
    '2. Last\n\nLast paragraph\n\n1. First\n\nFirst paragraph',
    '1. First\n\n1. First\n\nFirst paragraph\n\n2. Last\n\nLast paragraph',
    '1. First\n\n2. Last\n\nLast paragraph',
  ]) {
    test('拒绝缺失、乱序、重复或空章节：$body', () {
      strings['auth_privacy_body'] = body;
      write();
      expect(() => generateAgreementData(fixture), throwsFormatException);
    });
  }

  test('缺少英文或协议必填字段时拒绝生成', () {
    expect(() => generateAgreementData(fixture), throwsFormatException);
    strings.remove('auth_privacy_updated');
    write();
    expect(() => generateAgreementData(fixture), throwsFormatException);
  });
}
