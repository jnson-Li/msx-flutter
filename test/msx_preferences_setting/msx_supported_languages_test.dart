import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_futures_data.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/msx_supported_locales.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_lan_change_page.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  testWidgets('合约名称按 App 的简体、繁体和英文语言显示', (tester) async {
    final appInfo = MSXAppInfoManager();
    final original = appInfo.appInfo;
    addTearDown(() => appInfo.initAppInfo(original));
    final contract = MSXFuturesSymbolModel.fromMap({
      'contractType': 'PREDICT',
      'cnName': '预测_合约',
      'enName': 'Prediction_Contract',
    });
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final naming = MSXFuturesDataUtil();
    for (final entry in const {
      'zh_CN': '预测合约',
      'zh_TW': '预测合约',
      'en': 'PredictionContract',
    }.entries) {
      appInfo.initAppInfo(MSXAppInfo(lang: entry.key));
      expect(naming.getSymbolName(symbol: contract, context: context),
          entry.value);
    }
  });

  const languages = {
    'en', 'zh_CN', 'zh_TW', 'ja', 'ko', 'es', 'tr', 'id', 'vi', 'ms', 'th',
  };

  // 设置页是可选语言的基准：资源、生成列表及运行时配置必须保持一致。
  test('设置页、ARB 和 App 运行时仅支持同一组十一种语言', () {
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

  // 接口沿用 cn/hk/in，本地资源使用 Flutter 标准 Locale；转换必须可往返。
  test('接口代码与本地代码映射一致', () {
    final options = MSXLanModel.getAllLan();
    expect(options.map((item) => item.key).toSet(),
        {'en', 'cn', 'hk', 'ja', 'ko', 'es', 'tr', 'in', 'vi', 'ms', 'th'});
    for (final item in options) {
      expect(MSXLanguageUtils.getApiLanuageToLocalLanguage(item.key), item.keyValue);
      expect(MSXLanguageUtils.getHttpApiLanguageCode(item.keyValue), item.key);
      expect(MSXLocalizations.getLocale(item.key),
          MSXLocalizations.getLocale(item.keyValue));
    }
    expect(MSXLocalizations.getLocale('in'), const Locale('id'));
    final notificationLanguages = MSXApiParamsLangUtils();
    for (final item in options) {
      expect(notificationLanguages.tagToLangString(item.key), item.content);
      expect(notificationLanguages.langToTag(item.content), item.key);
    }
  });

  test('全部语言资源覆盖英语基准的文案键', () {
    final base = jsonDecode(File('lib/l10n/intl_en.arb').readAsStringSync()) as Map;
    final keys = base.keys.cast<String>().where((key) => !key.startsWith('@')).toSet();
    for (final locale in languages) {
      final data = jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync()) as Map;
      expect(data['@@locale'], locale);
      final actualKeys = data.keys.cast<String>()
          .where((key) => !key.startsWith('@')).toSet();
      // 字符串键使用集合差集校验，避免通用 Set matcher 对每个键遍历整个集合。
      expect(keys.difference(actualKeys), isEmpty,
          reason: '$locale 文案必须完整，不能依赖生成器回退英语');
      expect(actualKeys.difference(keys), isEmpty,
          reason: '$locale 不得出现英语基准之外的文案键');
      for (final key in keys) {
        if ((base[key] as String).trim().isNotEmpty) {
          expect((data[key] as String).trim(), isNotEmpty,
              reason: '$locale/$key 不得以空白文案代替翻译');
        }
      }
    }
  });

  // 法律正文按用户要求保留英语；界面译文仍必须完整保留运行时参数。
  test('新增六语保留英语法律条款，并保持全部参数占位符', () {
    final base = jsonDecode(File('lib/l10n/intl_en.arb').readAsStringSync()) as Map;
    // 双花括号内的 leader 等标识符仍为参数；带空格的提示短语属于可翻译文案。
    final parameters = RegExp(r'\{\{(?:[A-Za-z_]\w*|\d+)\}\}|\{(?:[A-Za-z_]\w*|\d+)\}');
    for (final locale in ['es', 'tr', 'id', 'vi', 'ms', 'th']) {
      final data = jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync()) as Map;
      for (final key in [
        'auth_privacy_body', 'auth_terms_body', 'future_forecast_agreedoc',
        'futures_follower_agreement_content', 'futures_trader_agreement',
        'xcard_terms_modal_intro', 'xcard_terms_usage_li_8',
      ]) {
        expect(data[key], base[key], reason: '$locale/$key 法律正文保留英语');
      }
      for (final key in base.keys.cast<String>().where((key) => !key.startsWith('@'))) {
        final expected = parameters.allMatches(base[key] as String)
            .map((match) => match.group(0)!).toList()..sort();
        final actual = parameters.allMatches(data[key] as String)
            .map((match) => match.group(0)!).toList()..sort();
        expect(actual, expected, reason: '$locale/$key 参数不得翻译或丢失');
        expect(data[key], isNot(contains(RegExp(r'ZXQ\d+QXZ|__MSX_PARAM_\d+__'))));
      }
    }
  });

  for (final locale in ['es', 'tr', 'id', 'vi', 'ms', 'th']) {
    testWidgets('$locale 加载实际译文及 Flutter 原生控件本地化', (tester) async {
      await Lokalise.initMock();
      await tester.pumpWidget(MaterialApp(
        locale: Locale(locale),
        supportedLocales: MSXLocalizations.supported,
        localizationsDelegates: MSXLocalizations.localizationsDelegates,
        home: Builder(builder: (context) {
          expect(Localizations.localeOf(context).languageCode, locale);
          expect(MaterialLocalizations.of(context).okButtonLabel, isNotEmpty);
          expect(Lt.of(context).jc_search, isNot('Search'));
          return const SizedBox.shrink();
        }),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  test('未开放的系统语言仍回退英语', () {
    expect(basicLocaleListResolution([const Locale('fr')], MSXLocalizations.supported),
        const Locale('en'));
  });
}
