import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_document_sheet.dart';
import 'package:msx/msx_biz/msx_user_center/msx_agreement/msx_agreement_data.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_lan_change_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  const englishLegalLocales = ['es', 'tr', 'id', 'vi', 'ms', 'th'];
  const locales = ['en', 'ja', 'ko', 'zh_CN', 'zh_TW', ...englishLegalLocales];
  Map<String, dynamic> resource(String locale) =>
      jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync())
          as Map<String, dynamic>;
  final original =
      File('test/fixtures/privacy_policy_en.txt').readAsLinesSync();

  setUpAll(() async => Lokalise.initMock());

  // 十一语资源、生成配置和设置入口必须一致，防止语言入口与实际资源脱节。
  test('ARB、生成的 App 语言和个人中心支持相同的十一种语言', () {
    final files = Directory('lib/l10n')
        .listSync()
        .whereType<File>()
        .map((file) => file.uri.pathSegments.last)
        .where((name) => RegExp(r'^intl_.+\.arb$').hasMatch(name));
    expect(files, unorderedEquals(locales.map((locale) => 'intl_$locale.arb')));
    expect(MSXLanModel.getAllLan().map((item) => item.keyValue),
        unorderedEquals(locales));
    expect(Lt.supportedLocales.map((locale) => locale.toString()),
        unorderedEquals(locales));
  });

  test('英文政策完整保留 Word 正文、运营主体、日期和结尾', () {
    final strings = resource('en');
    expect(strings['auth_privacy_title'], original[0]);
    expect(strings['auth_privacy_updated'], original[2]);
    expect(strings['auth_privacy_body'],
        [original[1], ...original.skip(3)].join('\n\n'));
  });

  // 新增六语按约定保留英语法律文本，标题、日期和章节也不能混入其他语言。
  for (final locale in englishLegalLocales) {
    test('$locale 隐私政策和服务条款完整保留英语', () {
      final strings = resource(locale);
      final english = resource('en');
      for (final kind in ['privacy', 'terms']) {
        for (final field in ['title', 'updated', 'headings', 'body']) {
          final key = 'auth_${kind}_$field';
          expect(strings[key], english[key], reason: '$locale/$key');
        }
      }
    });
  }

  for (final locale in locales) {
    test('$locale 两个协议入口保留相同的完整文本和章节', () {
      final strings = resource(locale);
      final sections =
          agreementSectionsByLang(MSXAgreementType.privacyProtection, locale);
      final headings = (strings['auth_privacy_headings'] as String).split('\n');
      expect(sections, hasLength(20));
      expect(headings, hasLength(19));
      expect(sections.first.mainTitle, strings['auth_privacy_title']);
      expect(sections.first.updateTime, strings['auth_privacy_updated']);
      expect(sections.first.updateTime, contains('2026'));
      expect(sections.skip(1).map((section) => section.title), headings);
      final body = [sections.first.subTitle!];
      for (final section in sections.skip(1)) {
        body.addAll([section.title!, ...section.content]);
      }
      expect(body.join('\n\n'), strings['auth_privacy_body']);
      final paragraphs = (strings['auth_privacy_body'] as String).split('\n\n');
      final source = [original[1], ...original.skip(3)];
      expect(paragraphs, hasLength(source.length));
      // 按段落核对条款编号、厂商和联系方式，避免翻译时漏掉隐私披露或改写主体。
      for (var i = 0; i < source.length; i++) {
        final number = RegExp(r'^\d+(?:\.\d+)?\.? ').firstMatch(source[i]);
        if (number != null) expect(paragraphs[i], startsWith(number.group(0)!));
        for (final token in [
          'Sumsub',
          'Adjust',
          'DXRisk',
          'IDFA',
          'ATT',
          'MSX FinTech Holding Limited',
          'support@msx.tech',
          'https://msx.tech'
        ]) {
          expect(token.allMatches(paragraphs[i]).length,
              token.allMatches(source[i]).length,
              reason: '$locale 第 $i 段 $token');
        }
      }
      expect((strings['auth_register_terms_notice'] as String),
          contains(strings['auth_privacy_link']));
    });
  }

  // 十一语均用真实弹窗验证日期和政策结尾；未开放的法语仍应回退英语。
  for (final locale in [...locales, 'fr']) {
    testWidgets('$locale 隐私弹窗可读到最新政策结尾且无布局异常', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pieces = locale.split('_');
      final expected = resource(locale == 'fr' ? 'en' : locale);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: Locale(pieces.first, pieces.length == 2 ? pieces.last : null),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(body: MSXAuthDocumentSheet(privacy: true)),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text(expected['auth_privacy_updated']), findsOneWidget);
      final lastParagraph =
          (expected['auth_privacy_body'] as String).split('\n\n').last;
      await tester.ensureVisible(find.text(lastParagraph));
      await tester.pumpAndSettle();
      expect(find.text(lastParagraph).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
