import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_untils/msx_help_center.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('help center uses the current H5 domain and localized route', () {
    MSXLineSwitchManager().currentLine = MSXNetworkLine(
      name: 'line-test',
      mainHost: 'https://api.example.com',
      h5BaseUrl: 'https://demo.msxzcun.click',
    );
    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'zh_CN'));

    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://demo.msxzcun.click/zh-CN/help-center?hidNav=true',
    );

    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'en'));
    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://demo.msxzcun.click/en/help-center?hidNav=true',
    );

    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'zh_TW'));
    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://demo.msxzcun.click/zh-TW/help-center?hidNav=true',
    );
    // 帮助中心沿用 App 的繁体地区，旧 H5 路由仍保持香港地区映射。
    expect(MSXAppInfoManager().getHelpCenterLang(), 'zh-TW');
    expect(MSXAppInfoManager().getWebLang(), 'zh-HK');

    MSXLineSwitchManager().currentLine = MSXNetworkLine(
      name: 'line-pre',
      mainHost: 'https://api.pre.msxzcun.click',
      h5BaseUrl: 'https://pre.msxzcun.click',
    );
    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'zh_CN'));
    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://pre.msxzcun.click/zh-CN/help-center?hidNav=true',
    );
  });

  test('Zendesk web and API links use the MSX workspace', () {
    expect(MSXHelpCenter.baseZendeskUrl, 'https://msx.zendesk.com/hc/');
    expect(MSXHelpCenter.baseZendeskApi,
        'https://msx.zendesk.com/api/v2/help_center/');
  });
}
