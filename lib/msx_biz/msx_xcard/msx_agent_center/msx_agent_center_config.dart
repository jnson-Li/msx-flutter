import 'package:msx/msx_env_config.dart';

/// XCard 代理商 H5 的环境地址与免登入口拼接规则。
class MSXAgentCenterConfig {
  MSXAgentCenterConfig._();

  /// 免登中转页相对代理商 H5 根路径的位置。
  static const ssoPath = 'pages/auth/sso';

  /// 按 App 环境返回代理商 H5 根地址（以 `/` 结尾）。
  ///
  /// 各环境使用 XCard 已确认的配对地址，一一对应：
  /// develop → xcard-dev、test → xcard-qa、pre → xcard-stg、prd → xcard 生产域名，
  /// 统一挂载在 `{域名}/agent-h5/` 下。
  /// 返回 null 时调用方不展示入口，避免把票据发往不匹配的 H5。
  static String? h5BaseUrl([MSXEnv? env]) {
    switch (env ?? jcEnv) {
      case MSXEnv.develop:
        return 'https://xcard-dev.msxzcun.click/agent-h5/';
      case MSXEnv.test:
        return 'https://xcard-qa.msxzcun.click/agent-h5/';
      case MSXEnv.pre:
        return 'https://xcard-stg.msxzcun.click/agent-h5/';
      case MSXEnv.prd:
        return 'https://xcard.msxzcun.click/agent-h5/';
    }
  }

  /// 拼接免登中转页地址：`{base}pages/auth/sso?ticket=…&redirect=…&hidNav=true`。
  ///
  /// 使用 Uri 统一编码查询参数；redirect 为空时省略，由 H5 使用票内裁定的落地路径。
  /// hidNav=true 声明 H5 自绘头部，原生导航栏从入口起隐藏，换票重定向后按 sticky 规则保持。
  static String buildSsoEntryUrl({
    required String baseUrl,
    required String ticket,
    String? redirect,
  }) {
    final base = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/');
    return base.resolve(ssoPath).replace(queryParameters: {
      'ticket': ticket,
      if (redirect != null && redirect.isNotEmpty) 'redirect': redirect,
      'hidNav': 'true',
    }).toString();
  }
}
