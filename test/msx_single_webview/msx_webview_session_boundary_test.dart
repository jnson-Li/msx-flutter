import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

class _WebView extends MSXWebViewController {
  _WebView() : super.withoutPlatformView();

  final tokenDomains = <String>[];
  final requests = <Uri>[];
  Completer<void>? pendingCookie;
  Completer<void>? pendingExternalCookie;
  Completer<void>? logoutCleanup;

  @override
  Future<void> waitForLogoutCookies() async {
    await logoutCleanup?.future;
  }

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
    await pendingCookie?.future;
  }

  @override
  void navigateWebView(Uri uri) => requests.add(uri);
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
      ..onInit()
      ..logoutCleanup = Completer<void>();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/current');
    controller.loadUrl(target.toString());
    await _flush();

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
      ..pendingCookie = Completer<void>()
      ..logoutCleanup = Completer<void>();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/first');
    controller.loadUrl(target.toString());
    await _flush();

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
      ..onInit()
      ..logoutCleanup = Completer<void>();
    addTearDown(controller.onClose);
    final target = Uri.parse('https://h5.example.com/current');
    final external = Uri.parse('https://external.example.org/next');
    controller.loadUrl(target.toString());
    await _flush();

    _logout();
    await _flush();
    controller.loadUrl(external.toString());
    await _flush();
    controller.logoutCleanup!.complete();
    await _flush();

    expect(controller.requests, [target, external]);
  });
}
