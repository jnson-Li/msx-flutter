import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/l10n/generated/l10n.dart';

class MSXJCLokalise {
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
      case "zh_CN":
        return const Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN');
      case "zh_TW":
        return const Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW');
      default:
        return Locale.fromSubtags(languageCode: locale);
    }
  }

  // 更新本地翻译
  static void updateTranslations() {
    if (kDebugMode) {
      return;
    }
    Lokalise.instance.update().then((value) {
    }).onError((error, stackTrace) {
    });
  }
}


