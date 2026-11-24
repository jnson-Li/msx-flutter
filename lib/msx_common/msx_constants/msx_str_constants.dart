
///静态常量
class MSXStringConstants{
  static final String newPackagesName = "com.msx.exapp";// Android 正式发布包名，MSXPro / MSXProPlay 共用
}


/// 存储的key
class MSXMmkvKeyConstants{
  static final String kGesturePasswordValueKey = "kGesturePasswordValueKey" ;//android 设置收拾密码;

  static final String MSXUpDownColorSettingsPage = "flutter_up_down_color_settings"; //涨跌颜色设置

  static final String kLocalAuthOpenKey = 'kLocalAuthOpenKey';

  static final String kIOSLocalAuthOpenKey = 'kLocalAuthIsOpen'; ///ios的

  static final String kAndroidLocalAuthOpenKey = 'hasFinger';//android的

  static final String kRechargeNoMoreList = "kRechargeNoMoreList";

  static final String languageCode = "language_code";

  static final String isUserSettingLanguage = "is_user_setting_language";

  static final String appTheme = "app_theme";

  static const String kAndroidDeviceIdKey = 'msx_android_device_id';
}

class MSXConstants{
  static final defaultCoinList =  ["btc_usdt", "eth_usdt", "xrp_usdt", "sol_usdt", "bnb_usdt", "trx_usdt"];

  /// RWA 现货、RWA 合约自选为空时的推荐交易对。顺序即空态卡片顺序。
  static final defaultRwaCoinList = [
    "aapl_usdt",
    "amzn_usdt",
    "googl_usdt",
    "meta_usdt",
    "nvda_usdt",
    "tsla_usdt",
  ];
}