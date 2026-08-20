import 'package:msx/msx_common/msx_app_info_manager.dart';

/// 获取[language]对应的 z理财宝播放链接
String getFinanceLanguagePlayUrl() {
  String language = MSXAppInfoManager().appInfo?.lang ?? '';

  switch (language) {
    case 'en':
      return '';
    case 'id':
      return '';
    case 'ru':
      return '';
    case 'zh_TW':
      return '';
    case 'zh_CN':
      return '';
    case 'tr':
      return '';
    case 'ko':
      return '';
    case 'es':
      return '';
    case 'vi':
      return '';
    default:
      return '';
  }
}

/// 质押视频链接
String getStakeLanguagePlayUrl() {
  String language = MSXAppInfoManager().appInfo?.lang ?? '';

  switch (language) {
    case 'en':
      return "";
    case 'id':
      return '';
    case 'ru':
      return '';
    case 'zh_TW':
      return '';
    case 'zh_CN':
      return '';
    case 'tr':
      return '';
    case 'ko':
      return '';
    case 'es':
      return '';
    case 'vi':
      return '';
    default:
      return '';
  }
}
