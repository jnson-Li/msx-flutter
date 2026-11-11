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
    return formatCommissionRateDecimal(Decimal.parse(rate.toString()));
  }

  /// 与 [formatCommissionRate] 规则一致，直接接收精确的 Decimal 比例，避免再经过 double。
  static String formatCommissionRateDecimal(Decimal? rate) {
    if (rate == null) {
      return "--";
    }
    final percent = rate * Decimal.fromInt(100);
    return "${percent.toString().toPercentsString(scale: 2, mode: MSXRoundingMode.truncate) ?? "--"}%";
  }

  /// 将接口下发的返佣份额（JSON 数值）在解析边界转为 Decimal，并限制在 0～1。
  /// [rate] 为空或非有限数时返回 null，由调用方决定回退值。
  static Decimal? toCommissionShare(num? rate) {
    if (rate == null || !rate.isFinite) {
      return null;
    }
    final share = Decimal.parse(rate.toString());
    if (share < Decimal.zero) return Decimal.zero;
    if (share > Decimal.one) return Decimal.one;
    return share;
  }

  /// 被邀请人交易量是否达到申请合伙人门槛（金额字符串，Decimal 精确比较）。
  /// 字段缺失按 0 处理，与原逻辑一致；任一值非法时返回 false，避免误开放申请入口。
  static bool reachesTradeLimit(String? tradeAmount, String? limitAmount) {
    final amount = Decimal.tryParse((tradeAmount ?? "0").trim());
    final limit = Decimal.tryParse((limitAmount ?? "0").trim());
    if (amount == null || limit == null) return false;
    return amount >= limit;
  }

  /// 接口小数位上限（文档：数值或十进制字符串，最多 18 位小数）
  static const int commissionRateMaxScale = 18;

  /// 合伙人本人实际返佣率 = 总返佣率 × 本人份额。
  /// 结果向下截断到 18 位小数，保证不超过总返佣率且满足接口精度上限。
  static Decimal partnerSelfRate(Decimal totalRate, Decimal share) {
    return (totalRate * share).floor(scale: commissionRateMaxScale);
  }

  /// 由合伙人本人实际返佣率反推本人份额（0～1），用于滑块默认位置与份额展示。
  /// 总率缺失或 ≤0 时无法换算，返回 null；本人率超出 0～总率时钳位。
  static Decimal? partnerShare(Decimal? totalRate, Decimal? selfRate) {
    if (totalRate == null || totalRate <= Decimal.zero || selfRate == null) {
      return null;
    }
    if (selfRate <= Decimal.zero) return Decimal.zero;
    if (selfRate >= totalRate) return Decimal.one;
    return (selfRate / totalRate).toDecimal(scaleOnInfinitePrecision: commissionRateMaxScale);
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
