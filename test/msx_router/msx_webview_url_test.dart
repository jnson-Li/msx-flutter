import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // URL 处理会读取线路单例；隔离其原生网络监听，避免测试触发线路请求。
  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['none'],
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (_) async => null,
    );
  });

  test('清理运营链接在查询分隔符前的空白，保留福利中心路径和隐藏导航声明', () {
    final result = handleWebViewUrl(
      'https://qa.msxzcun.click/zh-CN/benefit-center ?hidNav=true',
    );
    expect(result, 'https://qa.msxzcun.click/zh-CN/benefit-center?hidNav=true');
    expect(Uri.parse(result!).path, '/zh-CN/benefit-center');
    expect(parseHidNavFromUrl(result), isTrue);
  });

  test('清理首尾空白及查询前的制表、换行和全角空格', () {
    expect(
      handleWebViewUrl(
          ' \nhttps://example.com/page\t\n\u3000?hidNav=true \r\n'),
      'https://example.com/page?hidNav=true',
    );
    expect(handleWebViewUrl(' \thttps://example.com/page\r\n'),
        'https://example.com/page');
  });

  test('兼容 hash 路由查询前的空白', () {
    final result =
        handleWebViewUrl('https://example.com/#/benefit-center ?hidNav=true');
    expect(result, 'https://example.com/#/benefit-center?hidNav=true');
    expect(parseHidNavFromUrl(result), isTrue);
  });

  test('合法链接、编码空格及参数值中的空白保持不变', () {
    for (final url in [
      'https://example.com/page?hidNav=true',
      'https://example.com/a%20b?name=hello%20world&plus=a+b#section',
      'https://example.com/page?name=hello world&redirect=/next ?key=value',
      'https://example.com/page?redirect=https%3A%2F%2Fother.com%2Fa%3Fx%3D1',
    ]) {
      expect(handleWebViewUrl(url), url);
    }
    expect(handleWebViewUrl('https://example.com/page ?name=hello world'),
        'https://example.com/page?name=hello world');
  });

  test('清理空白后仍执行原有占位符替换', () {
    expect(
      handleWebViewUrl(
          ' https://__h5Host__/page ?from=__from__&platform=__platform__ '),
      'https://${MSXLineSwitchManager().h5Host}/page?from=app&platform=${Platform.operatingSystem}',
    );
  });

  test('驼峰域名占位符替换为当前线路 host', () {
    final line = MSXLineSwitchManager();
    for (final placeholder in ['__msxHost__', '__financeHost__']) {
      expect(handleWebViewUrl('https://$placeholder/page'),
          'https://${line.appHost}/page');
    }
    expect(handleWebViewUrl('https://__h5Host__/page'),
        'https://${line.h5Host}/page');
  });

  test('用户 ID 和 pathLang 占位符保持原值', () {
    final session = MSXUserInfoCase();
    final previous = session.getUserInfoCase;
    addTearDown(() => session.setUserInfoCase = previous);
    session.setUserInfoCase = MSXUserInfoModel(userId: 42);
    final info = MSXAppInfoManager();
    expect(
      handleWebViewUrl('https://example.com/?uid=__userId__'
          '&path=__pathLang__&lang=__lang__&from=__from__&version=__version__'),
      'https://example.com/?uid=42'
          '&path=${info.getWebLang()}&lang=${info.getJCLang()}&from=app&version=4.23.0',
    );
    session.setUserInfoCase = null;
    expect(handleWebViewUrl('https://example.com/?uid=__userId__'),
        'https://example.com/?uid=');
  });

  test('旧名称不再替换，也不把新名称当成不区分大小写的协议', () {
    for (final placeholder in [
      '__jchost__', '__h5host__', '__financehost__', '__userid__',
      '__msxhost__', '__MSXHOST__',
      '__userID__',
    ]) {
      final url = 'https://example.com/$placeholder';
      expect(handleWebViewUrl(url), url);
    }
  });

  test('旧帮助中心语言占位符原样保留', () {
    const url = 'https://example.com/__zendeskLang__/article';
    expect(handleWebViewUrl(url), url);
  });

  test('null、空字符串和纯空白返回空字符串', () {
    expect(handleWebViewUrl(null), '');
    expect(handleWebViewUrl(''), '');
    expect(handleWebViewUrl(' \t\r\n\u3000'), '');
  });
}
