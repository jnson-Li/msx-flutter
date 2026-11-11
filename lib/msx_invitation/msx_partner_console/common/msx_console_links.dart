import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

/// 后台用到的站点链接，规则与 Web 合伙人后台一致，域名跟随 App 当前线路。
class MSXConsoleLinks {
  MSXConsoleLinks._();

  /// 当前线路的 Web 站点，例如 https://www.example.com，末尾不带斜杠。
  static String origin() {
    final base = MSXLineSwitchManager().h5BaseUrl;
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  /// 邀请注册链接：{站点}/{语言}/accounts/register?ref={邀请码}
  static String invite(String code) =>
      '${origin()}/${MSXAppInfoManager().getWebLang()}/accounts/register?ref=$code';

  /// 短链接前缀：{站点}/pro/，后面拼接短链接后缀。
  static String shortLinkDomain() => '${origin()}/pro/';
}
