import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart' show kIsStorePackage;
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

class _WebView extends MSXWebViewController {
  _WebView({String? sourceUrl, bool injectPlatformCredential = true,
      bool isDevToolPreview = false})
      : super.withoutPlatformView(
            sourceUrl: sourceUrl,
            isDevToolPreview: isDevToolPreview,
            injectPlatformCredential: injectPlatformCredential);

  final tokenDomains = <String>[];
  final sessionTokens = <String>[];
  final requests = <Uri>[];
  Completer<void>? pendingCookie;
  Completer<void>? pendingExternalCookie;
  Completer<void>? logoutCleanup;

  @override
  Future<void> waitForWebViewSessionCleanup() =>
      logoutCleanup?.future ?? super.waitForWebViewSessionCleanup();

  @override
  Future<void> writeWebViewCookie(
    String name,
    String value,
    String domain,
  ) async {
    if (name == 'lang' && domain.endsWith('example.org')) {
      await pendingExternalCookie?.future;
    }
    if (name != 'token') return;
    tokenDomains.add(domain);
    sessionTokens.add(value);
    await pendingCookie?.future;
  }

  @override
  void navigateWebView(Uri uri) => requests.add(uri);
}

class _UserManager extends MSXUserInfoManager {
  var cleanupCalls = 0;
  final cleanup = Completer<void>();

  @override
  Future<void> clearWebViewSession() {
    cleanupCalls++;
    return cleanupCalls == 1 ? cleanup.future : Future<void>.value();
  }
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void _logout() {
  eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final line = MSXLineSwitchManager();
    final previousLine = line.currentLine;
    final session = MSXUserInfoCase();
    final previousUser = session.getUserInfoCase;
    addTearDown(() {
      line.currentLine = previousLine;
      session.setUserInfoCase = previousUser;
    });
    line.currentLine = MSXNetworkLine(
      mainHost: 'https://api.example.com',
      h5BaseUrl: 'https://h5.example.com',
    );
    session.setUserInfoCase = MSXUserInfoModel(token: 'fixture-token');
  });

  test('仅当前线路的 HTTPS 入口写入会话 Cookie，并限定在目标主机', () async {
    final controller = _WebView();
    addTearDown(controller.onClose);

    for (final address in [
      'https://h5.example.com/page',
      'https://api.example.com/page',
      'https://external.example.org/page',
      'http://h5.example.com/page',
    ]) {
      controller.loadUrl(address);
      await _flush();
    }

    expect(controller.tokenDomains, ['h5.example.com', 'api.example.com']);
    expect(controller.requests, hasLength(4));
  });

  test('未登录时，可信页面正常打开且不会写入会话 Cookie', () async {
    MSXUserInfoCase().setUserInfoCase = null;
    final controller = _WebView();
    addTearDown(controller.onClose);

    controller.loadUrl('https://h5.example.com/page');
    await _flush();

    expect(controller.tokenDomains, isEmpty);
    expect(controller.requests, [Uri.parse('https://h5.example.com/page')]);
  });

  test('DevTool 开启时只向指定调试地址同步会话 Cookie', () async {
    final previous = MSXDevToolConfig.devOpen;
    addTearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(previous));
    MSXDevToolConfig.setDevOpenForCurrentRun(true);
    final controller = _WebView();
    addTearDown(controller.onClose);

    for (final url in [
      'http://localhost:3000/page',
      'http://127.0.0.1:8080/page',
      'https://localhost:4443/page',
      'http://localhost.example.org/page',
      'http://127.0.0.2:8080/page',
      'http://name@localhost:3000/page',
      'http://192.168.1.4:3000/page',
    ]) {
      controller.loadUrl(url);
      await _flush();
    }
    expect(controller.tokenDomains,
        kIsStorePackage ? isEmpty : ['localhost', '127.0.0.1', 'localhost']);
    expect(controller.requests, hasLength(7));

    MSXDevToolConfig.setDevOpenForCurrentRun(false);
    controller.tokenDomains.clear();
    controller.loadUrl('http://localhost:3000/next');
    await _flush();
    expect(controller.tokenDomains, isEmpty);
  });

  test('通用调试页只向入口 origin 暴露桥 token，退出后恢复匿名', () async {
    final previous = MSXDevToolConfig.devOpen;
    addTearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(previous));
    MSXDevToolConfig.setDevOpenForCurrentRun(true);
    const url = 'http://localhost:3000/page';
    final controller = _WebView(sourceUrl: url, isDevToolPreview: true)..onInit();
    addTearDown(controller.onClose);

    controller.loadUrl(url);
    await _flush();
    expect(controller.bridgeSessionToken,
        kIsStorePackage ? isNull : 'fixture-token');

    controller.loadUrl('http://localhost:3001/other');
    await _flush();
    expect(controller.bridgeSessionToken, isNull);
    controller.loadUrl('https://external.example.org/other');
    await _flush();
    expect(controller.bridgeSessionToken, isNull);
    expect(controller.tokenDomains, kIsStorePackage ? isEmpty : ['localhost']);

    controller.loadUrl(url);
    await _flush();
    MSXDevToolConfig.setDevOpenForCurrentRun(false);
    expect(controller.bridgeSessionToken, isNull);
    MSXDevToolConfig.setDevOpenForCurrentRun(true);
    _logout();
    await _flush();
    expect(controller.bridgeSessionToken, isNull);
  });

  test('控制器关闭后，迟到的 Cookie 初始化不会发起加载', () async {
    final controller = _WebView()..pendingCookie = Completer<void>();
    controller.loadUrl('https://h5.example.com/page');
    await _flush();
    expect(controller.tokenDomains, ['h5.example.com']);

    controller.onClose();
    controller.pendingCookie!.complete();
    await _flush();

    expect(controller.requests, isEmpty);
    expect(controller.currentProcessUri.value, isNull);
  });

  test('慢请求完成后不会覆盖随后发起的导航', () async {
    final controller = _WebView()..pendingCookie = Completer<void>();
    addTearDown(controller.onClose);

    controller.loadUrl('https://h5.example.com/first');
    controller.loadUrl('https://external.example.org/second');
    await _flush();
    controller.pendingCookie!.complete();
    await _flush();

    expect(controller.requests,
        [Uri.parse('https://external.example.org/second')]);
  });

  test('Cookie 初始化期间退出登录，旧会话不会继续加载页面', () async {
    final controller = _WebView()..pendingCookie = Completer<void>();
    addTearDown(controller.onClose);

    controller.loadUrl('https://h5.example.com/page');
    await _flush();
    expect(controller.tokenDomains, ['h5.example.com']);
    MSXUserInfoCase().setUserInfoCase = null;
    controller.pendingCookie!.complete();
    await _flush();

    expect(controller.requests, isEmpty);
  });

  test('外部页等待 Cookie 时退出登录仍会完成导航', () async {
    final controller = _WebView()
      ..onInit()
      ..pendingExternalCookie = Completer<void>();
    addTearDown(controller.onClose);
    controller.loadUrl('https://h5.example.com/current');
    await _flush();

    final external = Uri.parse('https://external.example.org/next');
    controller.loadUrl(external.toString());
    await _flush();
    _logout();
    await _flush();
    controller.pendingExternalCookie!.complete();
    await _flush();

    expect(controller.requests, [
      Uri.parse('https://h5.example.com/current'),
      external,
    ]);
    expect(controller.tokenDomains, ['h5.example.com']);
  });

  test('可信页等待退出清理完成后以未登录态重载', () async {
    final controller = _WebView()
      ..onInit();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/current');
    controller.loadUrl(target.toString());
    await _flush();

    controller.logoutCleanup = Completer<void>();
    _logout();
    await _flush();
    expect(controller.requests, [target]);

    controller.logoutCleanup!.complete();
    await _flush();
    expect(controller.requests, [target, target]);
    expect(controller.tokenDomains, ['h5.example.com']);
  });

  test('退出清理等待已发出的 token 写入，再以未登录态加载', () async {
    final controller = _WebView()
      ..onInit()
      ..pendingCookie = Completer<void>();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/first');
    controller.loadUrl(target.toString());
    await _flush();

    controller.logoutCleanup = Completer<void>();
    var cleanupStarted = false;
    final cleanup = MSXUserInfoManager.queueWebViewSessionCookie(() async {
      cleanupStarted = true;
      controller.logoutCleanup!.complete();
    });
    _logout();
    await _flush();
    expect(cleanupStarted, isFalse);
    expect(controller.requests, isEmpty);

    controller.pendingCookie!.complete();
    await cleanup;
    await _flush();
    expect(controller.requests, [target]);
    expect(controller.tokenDomains, ['h5.example.com']);
  });

  test('退出清理期间的较新导航不会被可信页重载覆盖', () async {
    final controller = _WebView()
      ..onInit();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/current');
    final external = Uri.parse('https://external.example.org/next');
    controller.loadUrl(target.toString());
    await _flush();

    controller.logoutCleanup = Completer<void>();
    _logout();
    await _flush();
    controller.loadUrl(external.toString());
    await _flush();
    controller.logoutCleanup!.complete();
    await _flush();

    expect(controller.requests, [target, external]);
  });

  test('直接切换子账号，新打开的 H5 等清理完成后才写入新账号', () async {
    final userCase = MSXUserInfoCase();
    userCase.setUserInfoCase =
        MSXUserInfoModel(userId: 1, accountId: 10, token: 'fixture-a');
    final userManager = _UserManager();
    userManager.updateUserInfo(
        userInfo: MSXUserInfoModel(userId: 1, accountId: 11, token: 'fixture-b'));

    final controller = _WebView();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/page');
    controller.loadUrl(target.toString());
    await _flush();

    expect(userManager.cleanupCalls, 1);
    expect(controller.sessionTokens, isEmpty);
    expect(controller.requests, isEmpty);
    userManager.cleanup.complete();
    await _flush();

    expect(controller.sessionTokens, ['fixture-b']);
    expect(controller.requests, [target]);
  });

  test('关闭凭据注入的业务站点也等待清理，外部站点可直接打开', () async {
    final cleanup = Completer<void>();
    final business = _WebView(injectPlatformCredential: false)
      ..logoutCleanup = cleanup;
    final external = _WebView()..logoutCleanup = cleanup;
    addTearDown(business.onClose);
    addTearDown(external.onClose);
    final businessUrl = Uri.parse('https://www.msx.tech/page');
    final externalUrl = Uri.parse('https://external.example.org/page');

    business.loadUrl(businessUrl.toString());
    external.loadUrl(externalUrl.toString());
    await _flush();
    expect(business.requests, isEmpty);
    expect(external.requests, [externalUrl]);

    cleanup.complete();
    await _flush();
    expect(business.requests, [businessUrl]);
    expect(business.sessionTokens, isEmpty);
  });

  test('同账号刷新令牌继续复用站点存储', () async {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, accountId: 10, token: 'fixture-a');
    final userManager = _UserManager();
    userManager.updateUserInfo(
        userInfo: MSXUserInfoModel(userId: 1, accountId: 10, token: 'fixture-b'));

    final controller = _WebView();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/page');
    controller.loadUrl(target.toString());
    await _flush();

    expect(userManager.cleanupCalls, 0);
    expect(controller.sessionTokens, ['fixture-b']);
    expect(controller.requests, [target]);
  });

  test('站点清理失败时阻止导航，重新加载成功后恢复', () async {
    final userManager = _UserManager();
    userManager.updateUserInfo(
        userInfo: MSXUserInfoModel(userId: 2, token: 'fixture-b'));
    final controller = _WebView();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/page');
    controller.loadUrl(target.toString());
    userManager.cleanup.completeError(StateError('cleanup failed'));
    await _flush();

    expect(controller.isBadWebUrl(), isTrue);
    expect(controller.requests, isEmpty);
    expect(controller.sessionTokens, isEmpty);
    controller.loadUrl(target.toString());
    await _flush();

    expect(userManager.cleanupCalls, 2);
    expect(controller.isBadWebUrl(), isFalse);
    expect(controller.sessionTokens, ['fixture-b']);
    expect(controller.requests, [target]);
  });
}
