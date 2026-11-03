import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_routers_host.dart';

class MSXInvitationUtils {
  /// 将接口下发的小数返佣比例格式化为百分比文案：比例 × 100，不再乘全局返佣系数，例如 0.58 -> 58%。
  /// [rate] 为空或为 NaN、Infinity 等非有限数时返回 "--"；保留两位小数并截断多余位。
  /// 使用 Decimal 运算，避免 double 乘 100 得到 57.99999999999999 后被截断成 57.99%。
  static String formatCommissionRate(num? rate) {
    // Decimal.parse 无法解析 NaN/Infinity，提前返回占位符，避免页面构建时抛出 FormatException
    if (rate == null || !rate.isFinite) {
      return "--";
    }
    final percent = Decimal.parse(rate.toString()) * Decimal.fromInt(100);
    return "${percent.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }

  // 跳转到申请合伙人h5页面
  static void getApplyH5Url() {
    pushToWebView(url: MSXAppInfoManager().getBaseH5("affiliate/application"));
  }

  static void getPartnerAdmin() {
    pushToWebView(url: MSXAppInfoManager().getBaseH5("affiliate/console"));
  }

  // 合约分享地址
  static String getContractShareUrl(String? code, String? symbol, MSXKlineMarketType coinType) {
    //未安装APP，打开H5,未登录时进入注册
    String registerUrl = getInvitationUrl(code);
    return registerUrl;
  }

  static String getInvitationUrl(String? code, {bool? isMajor}) {
    final appInfoManager = MSXAppInfoManager();
    String host = MSXLineSwitchManager().h5Host;
    String url = "";
    if (code == null) {
      url =
          "${appInfoManager.getScheme()}://$host/${appInfoManager.getWebLang()}/accounts/register?platform=${Platform.isAndroid ? 'android' : 'ios'}";
    } else {
      url =
          "${appInfoManager.getScheme()}://$host/${appInfoManager.getWebLang()}/accounts/register?ref=$code&platform=${Platform.isAndroid ? 'android' : 'ios'}";
    }
    return url;
  }

  // static String getShareContentUrl({bool? isMajor}) {
  //   final appInfoManager = MSXAppInfoManager();
  //   final lang = appInfoManager.appInfo?.lang ?? "en";
  //   String host = "jc.com";
  //   switch (appInfoManager.appInfo?.envMode) {
  //     case "test":
  //       host = "jc-qa.com";
  //       return "http://www.jc-qa.com/zh-CN/affiliate";
  //     default:
  //       if (isMajor == null) {
  //         host = appInfoManager.languageIsSimpleChinese() ? MSXAppInfoManager().chineseWWWHost() : "jc.com";
  //       } else if (isMajor == true) {
  //         host = "jc.com";
  //       } else {
  //         host = MSXAppInfoManager().chineseWWWHost();
  //       }
  //
  //       return "${appInfoManager.getScheme()}://www.$host/$lang/affiliate";
  //   }
  // }

  /// 获取测试、正式环境H5的地址
  // static String getWebH5AddressUrl({bool? isMajor}) {
  //   //isMajor:是否是主网链接
  //   final appInfoManager = MSXAppInfoManager();
  //   String host = "jc.com";
  //   switch (appInfoManager.appInfo?.envMode) {
  //     case "test":
  //       host = "jc-qa.com";
  //       break;
  //     default:
  //       if (isMajor == null) {
  //         host = appInfoManager.languageIsSimpleChinese() ? MSXAppInfoManager().chineseWWWHost() : "jc.com";
  //       } else if (isMajor == true) {
  //         host = "jc.com";
  //       } else {
  //         host = MSXAppInfoManager().chineseWWWHost();
  //       }
  //   }
  //   return "${appInfoManager.getScheme()}://www.$host/${appInfoManager.getWebLang()}/";
  // }
}
