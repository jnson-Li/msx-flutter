import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:intl/intl.dart';
import 'package:mmkv/mmkv.dart';

import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/l10n/msx_supported_locales.dart';

class MSXLocalizationUtils {
  static String getString(BuildContext context, String keyValue,
      {List<Object>? args}) {
    // 对不符合规则的key进行处理
    var key = "";
    if (keyValue == "SPOT_1008-1014/1020_title") {
      key = "SPOT_1008_1014_1020_title";
    } else {
      key = keyValue;
    }
    key = key.replaceAll('-', '_');
    key = key.replaceAll('/', '_');
    try {
      final value = Intl.message(
        key,
        name: key,
        locale: Localizations.localeOf(context).toString(),
      );
      if (value.isEmpty) return key;

      // 没参数直接返回
      if (args == null || args.isEmpty) {
        return value;
      }

      // 有参数 → 自己做替换
      var result = _format(value, args);
      return result;
    } catch (e) {
      return key;
    }
  }


  static String _format(String template, List<Object> args) {
    var result = template;
    for (int i = 0; i < args.length; i++) {
      result = result.replaceAll('{${i}}', args[i].toString());
    }
    return result;
  }

  // 保存语言设置到本地
  Future<void> saveLanguageToLocal(String languageCode) async {
    final mmkv = MMKV.defaultMMKV();
    logger.i("语言...保存${languageCode}");
    await mmkv.encodeString(MSXMmkvKeyConstants.languageCode, languageCode);
    await mmkv.encodeBool(MSXMmkvKeyConstants.isUserSettingLanguage, true);
  }

  // 获取本地语言
  Future<String> getCurrentLan() async {
    final mmkv = MMKV.defaultMMKV();
    logger.i(
        "语言...获取${mmkv.decodeString(MSXMmkvKeyConstants.languageCode) ?? "en"}");
    // 判断是否设置过语言，如果没有设置过，获取系统默认语言，系统默认语言不在支持语言内，使用英文
    if (!mmkv.decodeBool(MSXMmkvKeyConstants.isUserSettingLanguage)) {
      // 获取手机系统语言
      Locale systemLocale = _getSystemLocale();
      // 判断系统默认语言是否在支持的语言列表中(原来的写法)
      // String locale = _getSupportedLocale(systemLocale.languageCode);


      var sysLang = "en";
      if (systemLocale.languageCode == 'zh'&& systemLocale.countryCode!=null) {
        sysLang = systemLocale.languageCode + "_" + systemLocale.countryCode!;
      } else if(systemLocale.languageCode != 'zh') {
        sysLang = systemLocale.languageCode;
      }
      String locale = _getSupportedLocale(sysLang);
      logger.i("语言...获取第一次本地语言${locale}");
      return locale;
    } else {
      logger.i("语言...获取保存的本地语言${mmkv.decodeString(MSXMmkvKeyConstants.languageCode) ?? "en"}");
      if(mmkv.decodeString(MSXMmkvKeyConstants.languageCode) == "cn"){
        return "zh_CN";
      }else{
        return mmkv.decodeString(MSXMmkvKeyConstants.languageCode) ?? "en";
      }
    }
  }

  // 获取系统的默认语言
  Locale _getSystemLocale() {
    // 使用 PlatformDispatcher 获取当前的系统语言
    final systemLocale = PlatformDispatcher.instance.locales.isNotEmpty
        ? PlatformDispatcher.instance.locales.first
        : const Locale('en', ''); // 默认返回英语

    return systemLocale;
  }

  String _getSupportedLocale(String systemLocale) {// zh_TW zh_CN
    List<Locale> supportedLocales = MSXLocalizations.supported;
    //原来的写法
    // Locale matchedLocale = supportedLocales.firstWhere(
    //   (locale) => locale.languageCode.contains(systemLocale),zh
    //   orElse: () => Locale('en'),
    // );
    // 返回匹配的语言代码
    // return matchedLocale.languageCode;

    for (var locale in supportedLocales) {
      if (locale.languageCode.toLowerCase() == 'zh') {
        if (locale.countryCode != null) {
          String zhLocale = '${locale.languageCode}_${locale.countryCode}';
          if (zhLocale.toLowerCase() == systemLocale.toLowerCase()) {
            return zhLocale;
          }
        }
      }

      else {
        String baseSystemLang = systemLocale.contains('_')
            ? systemLocale.split('_')[0]
            : systemLocale;

        if (locale.languageCode.toLowerCase() == baseSystemLang.toLowerCase()) {
          return locale.languageCode;
        }
      }
    }

    return 'en';

  }
}
