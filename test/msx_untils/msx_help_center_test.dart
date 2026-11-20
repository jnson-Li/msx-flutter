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
      h5BaseUrl: 'https://dev.msxzcun.click',
    );
    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'zh_CN'));

    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://dev.msxzcun.click/zh-CN/help-center?hidNav=true',
    );

    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'en'));
    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://dev.msxzcun.click/en/help-center?hidNav=true',
    );

    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'zh_TW'));
    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://dev.msxzcun.click/zh-TW/help-center?hidNav=true',
    );
    // 帮助中心沿用 App 的繁体地区，旧 H5 路由仍保持香港地区映射。
    expect(MSXAppInfoManager().getHelpCenterLang(), 'zh-TW');
    expect(MSXAppInfoManager().getWebLang(), 'zh-HK');

    MSXLineSwitchManager().currentLine = MSXNetworkLine(
      name: 'line-pre',
      mainHost: 'https://api.stg.msxzcun.click',
      h5BaseUrl: 'https://stg.msxzcun.click',
    );
    MSXAppInfoManager().initAppInfo(MSXAppInfo(lang: 'zh_CN'));
    expect(
      MSXHelpCenter.helpCenterUrl,
      'https://stg.msxzcun.click/zh-CN/help-center?hidNav=true',
    );
  });

  test('只有当前站内帮助中心页面启用帮助文章分享', () {
    final center = Uri.parse(MSXHelpCenter.helpCenterUrl);
    expect(MSXHelpCenter.isHelpCenterPage(center), isTrue);
    final alternateLocale = center.replace(path: '/zh-TW/help-center/faq');
    expect(MSXHelpCenter.isHelpCenterPage(alternateLocale), isTrue);
    expect(
      MSXHelpCenter.isHelpCenterPage(
          center.replace(path: '${center.path}/announcement/public')),
      isTrue,
    );
    expect(
      MSXHelpCenter.isHelpCenterPage(center.replace(host: 'external.example')),
      isFalse,
    );
    expect(
      MSXHelpCenter.isHelpCenterPage(
          center.replace(path: '${center.path}-other')),
      isFalse,
    );
  });
}
