import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

class MSXAppInfoManager {
  static const String fixedH5Host = 'msx.tech';

  static final MSXAppInfoManager _singleton = MSXAppInfoManager._internal();

  MSXAppInfo? appInfo;

  factory MSXAppInfoManager() => _singleton;

  MSXAppInfoManager._internal();

  String? get versionCode => appInfo?.versionCode;

  String decimalSeparator() {
    return appInfo?.decimalSeparator ?? ".";
  }
  // H5 host 跟随线路切换接口（MSXLineSwitchManager）当前线路的 webHost，
  // 使切线后 H5 链接与接口 host 保持一致；线路配置缺失 h5BaseUrl 时回退默认域名，
  // 避免拼出 https://null/... 之类的非法链接
  String get h5Host {
    final lineHost = MSXLineSwitchManager().h5Host;
    if (lineHost.isEmpty || lineHost == 'null') {
      return "msx.tech";
    }
    return lineHost;
  }

  //获取h5前面公共的url
  String getBaseH5(String connectUrl) {
    final appInfoManager = MSXAppInfoManager();
    return "${appInfoManager.getScheme()}://$h5Host/${MSXAppInfoManager().getWebLang()}/$connectUrl";
  }

  /// 为不跟随线路切换的 H5 页面拼接固定官网域名。
  String getFixedBaseH5(String connectUrl) {
    return "${getScheme()}://$fixedH5Host/${getWebLang()}/$connectUrl";
  }

  //获取h5前面公共的url
  String getBaseH5MSXPayGateway(String path) {
    final appInfoManager = MSXAppInfoManager();
    return "${appInfoManager.getScheme()}://$h5Host/$path";
  }
  String getBaseH5MSXPayGatewayUtils(String path) {
    final appInfoManager = MSXAppInfoManager();
    return "${appInfoManager.getScheme()}://$h5Host/${MSXAppInfoManager().getWebLang()}/$path";
  }

  String getCaptchaLang() {
    switch (appInfo?.lang) {
      case "zh_CN":
        return "zh-cn";
      case "zh_TW":
        return "zh-tw";
      case "hi":
      case "vi":
      case "ms":
      case "th":
        return "en";
      default:
        return appInfo?.lang ?? "en";
    }
  }

  String getCryptoIcon(String key) {
    return 'https://storage.jucoin.online/1/currency/$key.png';
  }

  String getFuturesDemoTopDomain() {
    if (MSXAppInfoManager().appInfo?.envMode == "test") {
      return 'testnet';
    } else {
      return 'app';
    }
  }

  String getJCLang() {
    switch (appInfo?.lang) {
      case "zh_CN":
        return "cn";
      case "zh_TW":
        return "zh-HK";
      default:
        return appInfo?.lang ?? "en";
    }
  }

  String getScheme() {
    return "https";
  }

  String getSchemeCaptcha() {
    switch (appInfo?.envMode) {
      case "test":
      case "dev":
        return "https://";
      default:
        return isIpAddress(_getAppHost()) ? "https://" : "https://";
    }
  }

  String getWeb3Lang() {
    switch (appInfo?.lang) {
      case "zh_CN":
        return "zh-CN";
      case "zh_TW":
        return "zh-HK";
      // case 'id':
      //   return 'id';
      // case 'ko':
      //   return 'ko';
      // case 'ja':
      //   return 'ja';
      // case 'es':
      //   return 'es';
      // case 'th':
      //   return 'th';
      // case 'vi':
      //   return 'vi';
      // case 'tr':
      //   return 'tr';
      default:
        return "en";
    }
  }

  // // 合约 ws host
  // String _getFstreamHost() {
  //   switch (appInfo?.envMode) {
  //     case 'test':
  //     case 'dev':
  //       return 'fws.jcwork.net';
  //     default:
  //       return appInfo?.fstreamHost ?? 'fws.jcwork.net';
  //   }
  // }

  String getWebLang() {
    switch (appInfo?.lang) {
      case "zh_CN":
        return "zh-CN";
      case "zh_TW":
        return "zh-HK";
      case 'id':
        return 'id';
      case 'in':
        return 'id';
      case 'ko':
        return 'ko';
      case 'ja':
        return 'ja';
      case 'es':
        return 'es';
      case 'th':
        return 'th';
      case 'vi':
        return 'vi';
      case 'tr':
        return 'tr';
      case 'hi':
        return 'hi';
      case 'ms':
        return 'ms';
      default:
        return appInfo?.lang ?? "en";
    }
  }

  /// Help Center routes use locale tags such as `zh-CN`, unlike legacy H5 `zh-hans`.
  String getHelpCenterLang() {
    // Legacy H5 maps Traditional Chinese to zh-HK; Help Center uses the app's zh_TW locale.
    switch (appInfo?.lang) {
      case 'zh_CN':
        return 'zh-CN';
      case 'zh_TW':
        return 'zh-TW';
    }
    switch (getWebLang()) {
      case 'zh-hans':
        return 'zh-CN';
      case 'zh-hant':
        return 'zh-TW';
      default:
        return getWebLang();
    }
  }

  String getWSScheme() {
    switch (appInfo?.envMode) {
      case 'test':
      case 'dev':
        return 'wss';
      default:
        return 'wss';
    }
  }

  String getWWWHost() {
    // switch (appInfo?.envMode) {
    //   case "test":
    //     return "www.jcwork.net";
    //   default:
    //     return appInfo?.wwwHost ?? "www.jcwork.net";
    // }
    // print("current appHost=> ${MSXLineSwitchManager().appHost}");
    final appHost = MSXLineSwitchManager().appHost;
    switch (appInfo?.envMode) {
      case "test":
        return appHost;
      default:
        return appInfo?.wwwHost ?? appHost;
    }
  }

  String getZendeskLang() {
    switch (appInfo?.lang) {
      case 'id':
        return 'id-id';
      case 'ko':
        return 'ko-kr';
      case 'ja':
        return 'ja-jp';
      case 'es':
        return 'es-us';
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
      case 'in':
        return 'id-id';
      // case 'fil':
      //   return 'fil';
      // case 'km':
      //   return 'km';
      case 'ms':
        return 'ms-my';
      case 'pt':
        return "pt";
      default:
        return 'en-us';
    }
  }

  String groupSeparator() {
    return appInfo?.groupingSeparator ?? ",";
  }

  initAppInfo(MSXAppInfo? appInfo) {
    this.appInfo = appInfo;
  }

  bool isDark() {
    return appInfo?.themeMode == 'dark';
  }

  bool isIpAddress(String input) {
    return input.matches(RegExp(
        "^([01]?\\d\\d?|2[0-4]\\d|25[0-5])\\.([01]?\\d\\d?|2[0-4]\\d|25[0-5])\\.([01]?\\d\\d?|2[0-4]\\d|25[0-5])\\.([01]?\\d\\d?|2[0-4]\\d|25[0-5])\$"));
  }

  // /// 现货 ws host
  // String get streamHost => _getStreamHost();

  // /// 合约 ws host
  // String get fstreamHost => _getFstreamHost();

  // /// 合约 ws host
  // String get appHost => _getAppHost();

  bool isTestPackage() {
    switch (appInfo?.envMode) {
      case 'test':
      case 'dev':
        return true;
      default:
        return false;
    }
  }

  bool languageIsChinese() {
    return languageIsTwChinese() || languageIsSimpleChinese();
  }

  bool languageIsEn() {
    return appInfo?.lang == "en";
  }

  bool languageIsSimpleChinese() {
    return appInfo?.lang == "zh_CN";
  }

  bool languageIsTwChinese() {
    return appInfo?.lang == "zh_TW";
  }

  /// 系统语言是否是荷兰语
  bool sysLanguageIsDutch(context) {
    Locale currentLocale = Localizations.localeOf(context);
    if (currentLocale.toString().contains("NL") ||
        currentLocale.toString().contains("nl")) {
      return true;
    } else {
      return false;
    }
  }

  updateAppInfo(MSXAppInfo? appInfo) {
    this.appInfo = appInfo;
  }

  // // 现货 ws host
  // String _getStreamHost() {
  //   switch (appInfo?.envMode) {
  //     case 'test':
  //     case 'dev':
  //       return 'sws.jcwork.net';
  //     default:
  //       return appInfo?.streamHost ?? 'sws.jcwork.net';
  //   }
  // }

  String _getAppHost() {
    final appHost = MSXLineSwitchManager().appHost;
    return appHost;
    // switch (appInfo?.envMode) {
    //   case 'test':
    //   case 'dev':
    //     return 'www.jcwork.net';
    //   default:
    //     return MSXLineSwitchManager().appHost;
    // }
  }
}

extension MSXAppInfoExt on MSXAppInfo {
  MSXAppInfo copyNew() {
    return MSXAppInfo(
        themeMode: themeMode,
        lang: lang,
        rootHost: rootHost,
        envMode: envMode,
        currency: currency,
        versionName: versionName,
        versionCode: versionCode,
        packageId: packageId,
        deviceId: deviceId,
        deviceName: deviceName,
        userAgent: userAgent,
        appChannel: appChannel,
        clientCode: clientCode,
        os: os,
        wwwHost: wwwHost,
        wwwHostCN: wwwHostCN,
        streamHost: streamHost,
        fstreamHost: fstreamHost,
        decimalSeparator: decimalSeparator,
        groupingSeparator: groupingSeparator);
  }
}
