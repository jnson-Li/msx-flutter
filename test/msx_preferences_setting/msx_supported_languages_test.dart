import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_lan_change_page.dart';

void main() {
  const languages = {'en', 'zh_CN', 'zh_TW', 'ja', 'ko'};

  // 设置页是可选语言的基准：资源、生成列表及运行时配置必须保持一致。
  test('设置页、ARB 和 App 运行时仅支持同一组五种语言', () {
    final settings =
        MSXLanModel.getAllLan().map((item) => item.keyValue).toSet();
    final resources = Directory('lib/l10n')
        .listSync()
        .whereType<File>()
        .map((file) =>
            RegExp(r'intl_(.+)\.arb$').firstMatch(file.path)?.group(1))
        .whereType<String>()
        .toSet();
    expect(settings, languages);
    expect(resources, settings);
    expect(Lt.supportedLocales.map((locale) => locale.toString()).toSet(),
        settings);
    expect(MSXLocalizations.supported.map((locale) => locale.toString()).toSet(),
        settings);
  });

  test('应用不注册 Lokalise 远端翻译更新入口', () {
    final appSource = File('lib/msx_app.dart').readAsStringSync();
    final localizationSource =
        File('lib/l10n/msx_supported_locales.dart').readAsStringSync();
    final startupSource = File('lib/main.dart').readAsStringSync();
    expect(appSource, isNot(contains('updateTranslations')));
    expect(localizationSource, isNot(contains('Lokalise.instance.update')));
    expect(startupSource, contains('await Lokalise.initMock();'));
    expect(startupSource, isNot(contains('sdkToken:')));
  });

  for (final locale in languages) {
    test('$locale 仍能匹配到自身的本地化资源', () {
      final requested = MSXLocalizations.getLocale(locale);
      expect(basicLocaleListResolution([requested], MSXLocalizations.supported),
          requested);
      expect(Lt.delegate.isSupported(requested), isTrue);
    });
  }

  // 历史缓存或系统语言可能仍为已移除语言；沿用 Flutter 默认匹配回退英语。
  for (final locale in ['ms', 'vi', 'th']) {
    test('旧 $locale 语言设置回退英语', () {
      final requested = MSXLocalizations.getLocale(locale);
      expect(Lt.delegate.isSupported(requested), isFalse);
      expect(basicLocaleListResolution([requested], MSXLocalizations.supported),
          const Locale('en'));
    });
  }
}
