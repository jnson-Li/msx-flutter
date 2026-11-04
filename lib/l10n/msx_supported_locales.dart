import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:msx/l10n/generated/l10n.dart';

class MSXLocalizations {
  static const supported = Lt.supportedLocales;

  static const localizationsDelegates = [
    Lt.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  static Locale getLocale(String locale) {
    ///
    switch (locale) {
      // 接口及历史缓存使用 cn/hk/in，统一匹配本地 ARB 的标准语言代码。
      case "cn":
      case "zh_CN":
        return const Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN');
      case "hk":
      case "zh_TW":
        return const Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW');
      case 'in':
        return const Locale('id');
      default:
        return Locale.fromSubtags(languageCode: locale);
    }
  }
}


