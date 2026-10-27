import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_env_config.dart';

class MSXHelpCenter {
  MSXHelpCenter._();

  static String get helpCenterUrl {
    final appInfo = MSXAppInfoManager();
    return '${appInfo.getScheme()}://${appInfo.h5Host}/${appInfo.getHelpCenterLang()}/help-center?hidNav=true';
  }

  /// 搜索公告使用接口提供的三个路径段；缺失或非法值不能拼成详情地址。
  static String? announcementUrl(Map<String, dynamic> metadata) {
    final segments = <String>[];
    for (final field in ['categoryUrlSlug', 'urlSlug', 'uniqueId']) {
      final value = metadata[field];
      if (value is! String && !(field == 'uniqueId' && value is int)) {
        return null;
      }
      final segment = value.toString().trim();
      if (segment.isEmpty || segment == '.' || segment == '..' ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch(segment)) {
        return null;
      }
      segments.add(segment);
    }
    // 沿用帮助中心的线路、语言与导航配置，各字段独立编码以隔离路径和查询字符。
    final base = Uri.parse(helpCenterUrl);
    return base.replace(pathSegments: [
      ...base.pathSegments,
      'announcement',
      ...segments,
    ]).toString();
  }

  //获取zendesk tokne的接口
  static const String zendeskPath = "/ex/uaa/authorize/zendesk/token";

  static String zendeskToken = "";

  static const String androidZendeskChannelKey =
      "eyJzZXR0aW5nc191cmwiOiJodHRwczovL214Y20uemVuZGVzay5jb20vbW9iaWxlX3Nka19hcGkvc2V0dGluZ3MvMDFLRjNKRllZUzVWUTYyOU40MjhEWlFRNzcuanNvbiJ9";

  static const String iosZendeskChannelKey =
      "eyJzZXR0aW5nc191cmwiOiJodHRwczovL214Y20uemVuZGVzay5jb20vbW9iaWxlX3Nka19hcGkvc2V0dGluZ3MvMDFLRjNKRU4xMFhURUdWWTlUNkpKN0ZaWEMuanNvbiJ9";

  /// zendesk 域名
  static const baseZendeskUrl = 'https://msx.zendesk.com/hc/';

  /// zendeskAip 域名
  static const baseZendeskApi = 'https://msx.zendesk.com/api/v2/help_center/';

  /// 用户协议链接
  static const userProtocol = '/articles/5125459489054';

  /// 隐私条款链接
  static const userPrivateProtocol = '/articles/5492500551198';

  /// c2c商家认证指南
  static const c2cMerchantCertification = '/articles/14365859254031';

  /// c2c买卖指南
  static const c2cTradingGuide = '/articles/14366191976463';

  /// kyc认证指南
  static const kycCertificationGuide = '/articles/14366280123279';

  /// 首页公告
  static const homeNotice = '';

  /// 公告链接
  static const noticeApi = '/sections/5491827681310/articles.json';

  /// 合约开通协议
  static const contractOpenAgreement = '/articles/14366130678287';

  ///理财产品介绍
  static const managerMoneyProduct = '/articles/45037736440985';

  ///理财服务协议介绍
  static const managerMoneyAgreement = '/articles/45037394108441';

  /// P2P服务协议
  static const p2pServiceAgreement = '/articles/14366058892303';

  /// 合约平仓盈亏计算协议
  static const liquidationCalculationAgreement = '/articles/43499360134937';

  /// 带单员等级规则
  static const copyTradeGradeRule = '/articles/48136342906393';

  /// 带单分润说明
  static const copyTradeProfitSharingExplanation = '/articles/48136507275801';

  /// 跟单说明
  static const copyTradeFollowerExplanation = '/articles/48136507275801';

  /// 带单员协议
  static const copyTradeLeaderAgreement = '/articles/48135806661529';

  /// 跟单员协议
  static const copyTradeFollowAgreement = '/articles/48136088872601';

  /// 带单员等级规则
  static const copyTradeLeaderLevelRules = '/articles/48136342906393';

  static const web3H5SchemeTest = "https://wallet-dev.juchain.org/";

  /// ADL更多说明
  static const adlMoreLink =
      "/search/click?data=BAh7DjoHaWRsKwgZW3AJkCc6D2FjY291bnRfaWRpA4%2FfkjoJdHlwZUkiDGFydGljbGUGOgZFVDoIdXJsSSIBhmh0dHBzOi8vc3VwcG9ydC5qdWNvaW4uYmxvZy9oYy96aC1jbi9hcnRpY2xlcy80MzQ5OTU4NzEzMjE4NS0lRTUlOTAlODglRTclQkElQTYlRTQlQkElQTQlRTYlOTglOTMtJUU4JTg3JUFBJUU1JThBJUE4JUU1JTg3JThGJUU0JUJCJTkzBjsIVDoOc2VhcmNoX2lkSSIpNDBlMDdmMzAtZjk1OC00MzdiLWI4MDktYjdhYmIzOTcyZDA1BjsIRjoJcmFua2kGOgtsb2NhbGVJIgp6aC1jbgY7CFQ6CnF1ZXJ5SSIIQURMBjsIVDoScmVzdWx0c19jb3VudGkG--e6639dcbe7e86220006c40f81ec1bc0bcb5553ce";

  ///安全引导
  static const SAFE_GUIDE = '/articles/49926680098841';

  /// web3钱包忘记密码提示
  static const web3ForgetPswGuide =
      "/help/forgot-password?header=false&footer=false";

  ///首页未登录的相关提示 保护资产
  static const unLoginHomeSafeTip = "/articles/49926680098841";

  /// 股票快速开始教程链接
  static const stockQuickStart = "/articles/51085730190745";

  /// 获取zendesk链接
  static String getZendeskPathUrlWith(String url) {
    String lan = MSXAppInfoManager().getZendeskLang();
    return '${MSXHelpCenter.baseZendeskUrl}$lan$url';
  }

  /// 获取zendesk Api
  static String getZendeskApiWith(String url) {
    String lan = MSXAppInfoManager().getZendeskLang();
    return '${MSXHelpCenter.baseZendeskApi}$lan$url';
  }

  /// 获取web3的webview的link
  static String getWeb3ZendeskPathUrlWith(String url) {
    String lan = MSXAppInfoManager().getWeb3Lang();
    String scheme = isPrdEnv ? web3H5SchemePro : web3H5SchemeTest;
    return '$scheme$lan$url';
  }

  static String get web3H5SchemePro {
    return "${MSXLineSwitchManager().webWalletBaseUrl}/";
  }
}
