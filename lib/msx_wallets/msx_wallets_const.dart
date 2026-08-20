import 'package:dartx/dartx.dart';

List<Map<String, String>> legalTenderConfig = [
  {
    "key": "usd",
    "name": "USD",
    "decimal": "2",
  },
  {
    "key": "cny",
    "name": "CNY",
    "decimal": "2",
  },
  {
    "key": "hkd",
    "name": "HKD",
    "decimal": "2",
  },
  {
    "key": "krw",
    "name": "KRW",
    "decimal": "0",
  },
  {
    "key": "jpy",
    "name": "JPY",
    "decimal": "2",
  },
  {
    "key": "inr",
    "name": "INR",
    "decimal": "2",
  },
  {
    "key": "idr",
    "name": "IDR",
    "decimal": "2",
  },
  {
    "key": "php",
    "name": "PHP",
    "decimal": "2",
  },
  {
    "key": "khr",
    "name": "KHR",
    "decimal": "2",
  },
  {
    "key": "myr",
    "name": "MYR",
    "decimal": "2",
  },
  {
    "key": "eur",
    "name": "EUR",
    "decimal": "2",
  },
  {
    "key": "thb",
    "name": "THB",
    "decimal": "2",
  },
  {
    "key": "vnd",
    "name": "VND",
    "decimal": "2",
  },
  {
    "key": "try",
    "name": "TRY",
    "decimal": "2",
  },
];

int getLegalTenderDecimal(String legalTender) {
  Map<String, String>? config;

  for (var item in legalTenderConfig) {
    if (item['name']?.toLowerCase() == legalTender.toLowerCase()) {
      config = item;
      break;
    }
  }

  String decimal = config?['decimal'] ?? '';
  if (decimal.isEmpty) {
    return 2;
  }
  return decimal.toInt();
}

class MSXWalletsConst {
  /// 打开快捷提币
  static String fastSettingCode = '103';

  /// 提现
  static String withdrawCode = '101';
  //保存白名单地址
  static String innerSaveWhiteListAddress = '104';
}

// JC 智能链提示
String saveXSCChainKey = "SAVE_XSC_SMART_CHAIN";

///弹框详情
String showFreezeError = "SHOWFREEZREROR";

///后台提现错误码
String withdrawFreezeCode = "WITHDRAW_009";

///app充值广告码
String appRechargeAdCode = "1003";
