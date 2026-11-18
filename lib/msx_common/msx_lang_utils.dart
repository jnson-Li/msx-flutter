import 'dart:async';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_settings/msx_user_setting_repository.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_untils/msx_push_device_service.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';

class MSXLanguageUtils {

  static bool? isUpdateLanguage;

  /// 获取 api接口 header 语言标识
  /// headers[lang] = "zh"
  static String getHttpApiLanguageCode(String language) {
    if (language.isEmpty) {
      return "en";
    }

    switch (language) {
      case "id":
        return "in";
      case "zh_CN":
        return "cn";
      case "zh_TW":
        return "hk";
      default:
        return language;
    }
  }

  /// 获取 XCard / 全球速汇等 MyStonks 服务识别的 `my-stonks-lang` 请求头语言标识
  /// 对齐 Web 端 `msx_xcard_frontend/src/api/request.js` 与 RN 端 `src/api/request.js`：
  /// 简中统一映射为 `zh`，繁中统一映射为 `zh_TW`，其余受支持语种归一化为基础语言码，未知语种回退为 `en`。
  static String getMyStonksLanguageCode(String language) {
    final normalized = language.trim().toLowerCase().replaceAll('-', '_');
    if (normalized.isEmpty) {
      return 'en';
    }
    if (normalized == 'zh_tw' ||
        normalized == 'hk' ||
        normalized == 'zh_hk' ||
        normalized == 'zh_mo' ||
        normalized.contains('hant')) {
      return 'zh_TW';
    }
    if (normalized == 'zh' ||
        normalized == 'zh_cn' ||
        normalized == 'zh_sg' ||
        normalized == 'cn' ||
        normalized.startsWith('cn_') ||
        normalized.startsWith('zh_')) {
      return 'zh';
    }
    final baseCode = normalized.split('_').first;
    const supported = <String>{
      'en',
      'ja',
      'ko',
      'ru',
      'es',
      'pt',
      'th',
      'vi',
    };
    if (supported.contains(baseCode)) {
      return baseCode;
    }
    return 'en';
  }

  static String getApiLanuageToLocalLanguage(String apiLanguageCode) {
    if (apiLanguageCode.isEmpty) {
      return "en";
    }

    switch (apiLanguageCode) {
      case "in":
        return "id";
      case "cn":
        return "zh_CN";
      case "hk":
        return "zh_TW";
      default:
        return apiLanguageCode;
    }
  }

  /// 获取[language]对应的 zendesk 语言标识
  static String getZendeskLanguageCode(String language) {
    if (language.isEmpty) {
      return 'en-001';
    }
    switch (language) {
      case 'ko':
        return 'ko-kr';
      case 'ja':
        return 'ja-jp';
      case 'es':
        return 'es-001';
      case 'th':
        return 'th';
      case 'vi':
        return 'vi-vn';
      case 'zh_TW':
        return 'zh-tw';
      case 'zh_CN':
        return 'zh-cn';
      case 'tr':
        return 'tr';
      case 'hi':
        return 'hi';
      case 'id':
      case 'in':
        return 'id';
      case 'fil':
        return 'fil';
      case 'km':
        return 'km';
      case 'ms':
        return 'ms';
      case 'pt':
        return 'pt';
      default:
        return 'en-001';
    }
  }

  /// 更新 api 请求的语言
  static Future<bool?> updateApiLanguage() async {
    if(!MSXUserInfoManager().isLogin()) return null;
    if(isUpdateLanguage == true) return null;

    try {
      // 获取当前后端设置的语言
      String? apiLanguageCode = await MSXUserSettingRepository().userGetPushLang();
      final apiLanguage = getApiLanuageToLocalLanguage(apiLanguageCode ?? "");

      String? localLanguageCode = MSXAppInfoManager().appInfo?.lang;

      if(apiLanguage == localLanguageCode) return null;

      //await updateLocalLanguage(language: language, apiLanguageCode: apiLanguageCode ?? 'en', setApiLang: false);
      isUpdateLanguage = true;
      return true;
    } catch (err) {
      return false;
    }
  }

  /// 更新本地语言设置
  static Future<bool> updateLocalLanguage(
      {required String language, required String apiLanguageCode, bool setApiLang = true}) async {
    try {
      // 后端更新语言
      if(setApiLang && MSXUserInfoManager().isLogin()) {
        //final result = await MSXUserSettingRepository().userSetPushLang(language);
      }

      // 本地语言更新
      await MSXHostAppRepository().languageChanged(apiLanguageCode);
      MSXLocalizationUtils().saveLanguageToLocal(apiLanguageCode);
      unawaited(MSXPushDeviceService.instance.syncDevice(
        force: true,
        languageOverride: apiLanguageCode,
      ));
      eventBus.fire(MSXLanChangeNotify());

      return true;
    } catch (err) {
      return false;
    }
  }

  static void resetUpdateLanguage() {
    isUpdateLanguage = false;
  }
}

/// 服务器的语言映射关系
class MSXApiParamsLangUtils {
  String? tagToLangString(String tag) {
    switch (tag) {
      case "en":
        return "English";
      case 'ko':
        return '한국어';
      case "ja":
        return "日本語";
      case "hi":
        return "हिन्दी";
      case "in":
      case "id":
        return "Bahasa Indonesia";
      case "ms":
        return "Bahasa Malaysia";
      case "ru":
        return "Русский";
      case "es":
        return "Español";
      case "tr":
        return "Türkçe";
      case "vi":
        return "Tiếng Việt";
      case "th":
        return "ภาษาไทย";
      case "hk":
        return "繁體中文";
      case "zh":
      case "cn":
        return "简体中文";
      case "pt":
        return "Portuguese";//葡萄牙
      // case "ar":
      //   return "Arabic";//阿拉伯语
    }
    return null;
  }

  String? langToTag(String lang) {
    switch (lang) {
      case "English":
        return "en";
      case '한국어':
        return 'ko';
      case "日本語":
        return "ja";
      case "हिन्दी":
        return "hi";
      case "Bahasa Indonesia":
        return "in";
      case "Bahasa Malaysia":
        return "ms";
      case "Русский":
        return "ru";
      case "Español":
        return "es";
      case "Türkçe":
        return "tr";
      case "Tiếng Việt":
        return "vi";
      case "ภาษาไทย":
        return "th";
      case "繁體中文":
        return "hk";
      case "简体中文":
        return "cn";
      case "Portuguese":
        return "pt";
      // case "Arabic"://阿拉伯语
      //   return "ar";
    }
    return null;
  }
}
