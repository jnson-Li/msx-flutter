import 'dart:convert';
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
    expect(MSXJCLokalise.supported.map((locale) => locale.toString()).toSet(),
        settings);
  });

  test('pending 译文和下载过滤不再包含未开放语言', () {
    final pending =
        jsonDecode(File('lib/l10n/pending_lokalise.json').readAsStringSync())
            as Map;
    for (final translations in (pending['keys'] as Map).values) {
      final locales = (translations as Map)
          .keys
          .cast<String>()
          .where((key) => !key.startsWith('_'));
      expect(languages.containsAll(locales), isTrue);
    }
    final download = File('lokalise.sh').readAsStringSync();
    final filter = RegExp(r'--filter-langs\s+([^\s]+)')
        .firstMatch(download)!
        .group(1)!
        .split(',')
        .toSet();
    // cn 是 Lokalise 简体中文的源标识，下载时映射为 zh_CN，并非额外语言。
    expect(filter, {...languages, 'cn'});
    expect(download.contains(r'${LOKALISE_API_TOKEN:'), isTrue);
    expect(RegExp(r'--token\s+[a-f0-9]{20,}').hasMatch(download), isFalse);
  });

  test('下载凭据缺失时在访问外部服务或改写资源之前退出', () async {
    final result = await Process.run('sh', ['lokalise.sh'],
        environment: {'LOKALISE_API_TOKEN': ''});
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('LOKALISE_API_TOKEN'));
    expect(result.stdout, isEmpty);
  });

  for (final locale in languages) {
    test('$locale 仍能匹配到自身的本地化资源', () {
      final requested = MSXJCLokalise.getLocale(locale);
      expect(basicLocaleListResolution([requested], MSXJCLokalise.supported),
          requested);
      expect(Lt.delegate.isSupported(requested), isTrue);
    });
  }

  // 历史缓存或系统语言可能仍为已移除语言；沿用 Flutter 默认匹配回退英语。
  for (final locale in ['ms', 'vi', 'th']) {
    test('旧 $locale 语言设置回退英语', () {
      final requested = MSXJCLokalise.getLocale(locale);
      expect(Lt.delegate.isSupported(requested), isFalse);
      expect(basicLocaleListResolution([requested], MSXJCLokalise.supported),
          const Locale('en'));
    });
  }
}
