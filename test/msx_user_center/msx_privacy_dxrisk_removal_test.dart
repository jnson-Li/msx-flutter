import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_agreement/msx_agreement_data.dart';

// 顶象 DXRisk SDK 下线后，隐私政策不得再披露该第三方，且第 5 节小节编号必须连续。
// 协议文本有三处来源（页面数据、ARB、英文夹具），这里分别断言，并验证彼此一致。
void main() {
  const locales = [
    'en',
    'ja',
    'ko',
    'zh_CN',
    'zh_TW',
    'es',
    'tr',
    'id',
    'vi',
    'ms',
    'th',
  ];
  // 页面数据只有五种语言（zh_CN 对应数据键 zh），其余语言回退英文数据。
  const dataLocales = ['en', 'ja', 'ko', 'zh_CN', 'zh_TW'];

  Map<String, dynamic> resource(String locale) =>
      jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync())
          as Map<String, dynamic>;

  // 第 5 节“第三方服务提供商”下的小节标题，形如 5.1、5.2。
  List<String> subsectionTitles(Iterable<String> paragraphs) => [
        for (final text in paragraphs)
          if (RegExp(r'^5\.\d+ ').hasMatch(text)) text,
      ];

  List<int> subsectionNumbers(Iterable<String> titles) => [
        for (final title in titles)
          int.parse(RegExp(r'^5\.(\d+) ').firstMatch(title)!.group(1)!),
      ];

  for (final locale in locales) {
    test('$locale ARB 隐私政策不再提及 DXRisk，且 5.x 小节编号连续', () {
      final body = resource(locale)['auth_privacy_body'] as String;
      expect(body, isNot(contains('DXRisk')));
      final numbers = subsectionNumbers(subsectionTitles(body.split('\n\n')));
      // 保留 Sumsub、Adjust 与其他服务提供商三个小节。
      expect(numbers, [1, 2, 3]);
    });
  }

  for (final locale in dataLocales) {
    test('$locale 页面数据隐私政策不再提及 DXRisk，且与 ARB 正文一致', () {
      final sections =
          agreementSectionsByLang(MSXAgreementType.privacyProtection, locale);
      final texts = <String>[
        for (final section in sections) ...[
          if (section.mainTitle != null) section.mainTitle!,
          if (section.updateTime != null) section.updateTime!,
          if (section.subTitle != null) section.subTitle!,
          if (section.title != null) section.title!,
          ...section.content,
        ],
      ];
      expect(texts.where((text) => text.contains('DXRisk')), isEmpty);
      final numbers = subsectionNumbers(subsectionTitles(texts));
      expect(numbers, [1, 2, 3]);
      // 页面数据与 ARB 正文是两份独立维护的文本，段落内容与顺序必须一致，避免只改一处。
      final arbParagraphs =
          (resource(locale)['auth_privacy_body'] as String).split('\n\n');
      final body = <String>[
        for (final section in sections) ...[
          if (section.subTitle != null) section.subTitle!,
          if (section.title != null) section.title!,
          ...section.content,
        ],
      ];
      expect(body, arbParagraphs);
    });
  }

  test('英文夹具不再提及 DXRisk，小节编号连续且与 ARB 英文正文一致', () {
    final lines = File('test/fixtures/privacy_policy_en.txt').readAsLinesSync();
    expect(lines.where((line) => line.contains('DXRisk')), isEmpty);
    expect(subsectionNumbers(subsectionTitles(lines)), [1, 2, 3]);
    final body = [lines[1], ...lines.skip(3)].join('\n\n');
    expect(resource('en')['auth_privacy_body'], body);
  });

  test('保留的第三方服务商披露没有被误删', () {
    // 删除 DXRisk 只能去掉它自己的内容，Sumsub、Adjust 与 IDFA 说明必须保留。
    final body = resource('en')['auth_privacy_body'] as String;
    expect(body, contains('5.1 Sumsub — Identity Verification'));
    expect(body, contains('5.2 Adjust — Analytics and Attribution'));
    expect(body, contains('5.3 Other Service Providers'));
    expect(body, contains('including Adjust,'));
    expect(
        body,
        contains('MSX does not currently use Apple\'s Identifier for '
            'Advertisers (IDFA) for cross-application tracking through '
            'Adjust.'));
  });
}
