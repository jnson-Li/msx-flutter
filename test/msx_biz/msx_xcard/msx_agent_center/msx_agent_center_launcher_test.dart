import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_config.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_launcher.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_repository.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

const _validTicket = '0123456789abcdef0123456789abcdef';
const _base = 'https://x.xcard-global.com/agent-h5/';

/// 记录启动器对外部依赖的调用，便于断言各分支的可观察行为。
class _Harness {
  _Harness({
    this.login = true,
    this.baseUrl = _base,
    MSXAgentSsoTicketPoster? poster,
  }) : poster = poster ??
            ((path, {required apiErrorHandler}) async {
              requestCount++;
              return {
                'ticket': _validTicket,
                'expiresIn': 60,
                'redirect': '/pages/index/index',
              };
            });

  bool login;
  String? baseUrl;
  final MSXAgentSsoTicketPoster poster;
  static int requestCount = 0;
  int loginCalls = 0;
  int loadingShown = 0;
  int loadingHidden = 0;
  final opened = <String>[];
  final failures = <MSXAgentSsoFailure>[];

  MSXAgentCenterLauncher build() => MSXAgentCenterLauncher(
        repository: MSXAgentSsoRepository(poster: poster),
        isLogin: () => login,
        toLogin: () => loginCalls++,
        openSsoPage: opened.add,
        onFailure: failures.add,
        resolveBaseUrl: () => baseUrl,
        showLoading: () => loadingShown++,
        hideLoading: () => loadingHidden++,
      );
}

void main() {
  setUp(() => _Harness.requestCount = 0);

  group('MSXAgentCenterConfig.buildSsoEntryUrl', () {
    test('拼接中转页地址并编码 ticket 与 redirect', () {
      final url = MSXAgentCenterConfig.buildSsoEntryUrl(
        baseUrl: _base,
        ticket: _validTicket,
        redirect: '/pages/index/index',
      );
      final uri = Uri.parse(url);
      expect(uri.origin, 'https://x.xcard-global.com');
      expect(uri.path, '/agent-h5/pages/auth/sso');
      expect(uri.queryParameters, {
        'ticket': _validTicket,
        'redirect': '/pages/index/index',
        'hidNav': 'true',
      });
    });

    test('redirect 为空时省略，根地址缺少结尾斜杠也能正确拼接', () {
      final uri = Uri.parse(MSXAgentCenterConfig.buildSsoEntryUrl(
          baseUrl: 'https://x.xcard-global.com/agent-h5',
          ticket: _validTicket));
      expect(uri.path, '/agent-h5/pages/auth/sso');
      expect(uri.queryParameters, {'ticket': _validTicket, 'hidNav': 'true'});
    });

    test('入口地址声明 hidNav=true，WebView 解析后从首屏起隐藏原生导航栏', () {
      final url = MSXAgentCenterConfig.buildSsoEntryUrl(
          baseUrl: _base, ticket: _validTicket);
      expect(parseHidNavFromUrl(url), isTrue);
    });
  });

  group('shouldShowAgentCenterEntry', () {
    test('登录、状态 1 且已配置地址时展示', () {
      expect(
          shouldShowAgentCenterEntry(
              isLogin: true, agentStatus: 1, h5BaseUrl: _base),
          isTrue);
    });

    test('未登录、状态 0/2/缺失或环境未配置时隐藏', () {
      expect(
          shouldShowAgentCenterEntry(
              isLogin: false, agentStatus: 1, h5BaseUrl: _base),
          isFalse);
      for (final status in [0, 2, null]) {
        expect(
            shouldShowAgentCenterEntry(
                isLogin: true, agentStatus: status, h5BaseUrl: _base),
            isFalse,
            reason: 'status=$status');
      }
      expect(
          shouldShowAgentCenterEntry(
              isLogin: true, agentStatus: 1, h5BaseUrl: null),
          isFalse);
    });
  });

  group('MSXAgentCenterLauncher.launch', () {
    test('成功时申请新票并打开中转页，loading 成对展示和关闭', () async {
      final h = _Harness();
      final result = await h.build().launch(isActive: () => true);
      expect(result, MSXAgentCenterLaunchResult.opened);
      expect(h.opened, hasLength(1));
      expect(
          Uri.parse(h.opened.single).queryParameters['ticket'], _validTicket);
      expect(h.failures, isEmpty);
      expect(h.loadingShown, 1);
      expect(h.loadingHidden, 1);
    });

    test('每次点击都重新申请票据，不复用旧票', () async {
      final h = _Harness();
      final launcher = h.build();
      await launcher.launch(isActive: () => true);
      await launcher.launch(isActive: () => true);
      expect(_Harness.requestCount, 2);
      expect(h.opened, hasLength(2));
    });

    test('未登录时走统一登录流程，不请求票据', () async {
      final h = _Harness(login: false);
      final result = await h.build().launch(isActive: () => true);
      expect(result, MSXAgentCenterLaunchResult.needLogin);
      expect(h.loginCalls, 1);
      expect(_Harness.requestCount, 0);
      expect(h.opened, isEmpty);
    });

    test('环境未配置 H5 地址时提示不可用，不请求票据', () async {
      final h = _Harness(baseUrl: null);
      final result = await h.build().launch(isActive: () => true);
      expect(result, MSXAgentCenterLaunchResult.unavailable);
      expect(h.failures, [MSXAgentSsoFailure.serviceUnavailable]);
      expect(_Harness.requestCount, 0);
    });

    test('申请进行中重复点击被忽略，只发一次请求', () async {
      final completer = Completer<dynamic>();
      var calls = 0;
      final h = _Harness(poster: (path, {required apiErrorHandler}) {
        calls++;
        return completer.future;
      });
      final launcher = h.build();
      final first = launcher.launch(isActive: () => true);
      expect(launcher.isLaunching, isTrue);
      expect(await launcher.launch(isActive: () => true),
          MSXAgentCenterLaunchResult.busy);
      completer.complete({'ticket': _validTicket, 'expiresIn': 60});
      expect(await first, MSXAgentCenterLaunchResult.opened);
      expect(calls, 1);
      expect(launcher.isLaunching, isFalse);
    });

    test('签票被拒时提示对应原因，不打开页面', () async {
      final h = _Harness(
        poster: (path, {required apiErrorHandler}) async =>
            throw const MSXAgentSsoException(MSXAgentSsoFailure.notEligible),
      );
      final result = await h.build().launch(isActive: () => true);
      expect(result, MSXAgentCenterLaunchResult.failed);
      expect(h.failures, [MSXAgentSsoFailure.notEligible]);
      expect(h.opened, isEmpty);
      expect(h.loadingHidden, 1);
    });

    test('登录失效由请求层统一处理，启动器不重复提示', () async {
      final h = _Harness(
        poster: (path, {required apiErrorHandler}) async =>
            throw const MSXAgentSsoException(MSXAgentSsoFailure.sessionInvalid),
      );
      final result = await h.build().launch(isActive: () => true);
      expect(result, MSXAgentCenterLaunchResult.failed);
      expect(h.failures, isEmpty);
    });

    test('返回时页面已销毁则不跳转也不提示', () async {
      final h = _Harness();
      final result = await h.build().launch(isActive: () => false);
      expect(result, MSXAgentCenterLaunchResult.cancelled);
      expect(h.opened, isEmpty);
      expect(h.failures, isEmpty);
      expect(h.loadingHidden, 1);
    });

    test('失败后可再次进入', () async {
      var fail = true;
      final h = _Harness(poster: (path, {required apiErrorHandler}) async {
        if (fail) {
          throw const MSXAgentSsoException(
              MSXAgentSsoFailure.serviceUnavailable);
        }
        return {'ticket': _validTicket, 'expiresIn': 60};
      });
      final launcher = h.build();
      await launcher.launch(isActive: () => true);
      fail = false;
      expect(await launcher.launch(isActive: () => true),
          MSXAgentCenterLaunchResult.opened);
    });
  });
}
