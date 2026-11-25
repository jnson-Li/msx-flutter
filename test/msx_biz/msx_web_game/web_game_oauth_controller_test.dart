import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_oauth_controller.dart';

import 'web_game_test_support.dart';

String oauthMessage({String appId = 'app1', String? redirectUri}) {
  return jsonEncode({
    'type': 'requestOAuth',
    'payload': {
      'appId': appId,
      if (redirectUri != null) 'redirectUri': redirectUri,
    },
  });
}

void main() {
  late StubOpenPlatformRepository repository;
  late ScriptRecorder recorder;
  late int cancelledCount;
  late MSXWebGameOAuthController controller;
  MSXWebGameAppInfo appInfo = sampleAppInfo();

  setUp(() {
    repository = StubOpenPlatformRepository();
    recorder = ScriptRecorder();
    cancelledCount = 0;
    appInfo = sampleAppInfo();
    repository.onAuthorize = (appId, session, redirectUri) async =>
        const MSXAuthorizeResult(code: 'code-1', autoLogin: true);
    controller = MSXWebGameOAuthController(
      repository: repository,
      getSession: () => 'session-token',
      getAppInfo: (appId) async => appInfo,
      texts: const FakeWebGameTexts(),
      runScript: recorder.call,
      onCancelled: () => cancelledCount++,
    );
  });

  test('autoLogin 默认开启：不弹窗直接换码并回调 H5，使用当前登录 session', () async {
    controller.handleBridgeMessage(oauthMessage());
    await settleAsync();
    await settleAsync();

    expect(controller.modal.value.visible, isFalse);
    expect(repository.authorizeCalls, 1);
    expect(repository.lastSession, 'session-token');
    expect(recorder.scripts.single, contains('onOAuthSuccess'));
    expect(recorder.scripts.single, contains('"code":"code-1"'));
  });

  test('autoLogin 为 false：先弹授权确认窗，确认后才换码', () async {
    appInfo = sampleAppInfo(extraInfo: {'autoLogin': false});
    controller.handleBridgeMessage(oauthMessage());
    await settleAsync();

    expect(controller.modal.value.visible, isTrue);
    expect(controller.modal.value.mode, MSXOAuthModalMode.oauth);
    expect(repository.authorizeCalls, 0);

    await controller.onConfirm();
    expect(controller.modal.value.visible, isFalse);
    expect(repository.authorizeCalls, 1);
    expect(recorder.scripts.single, contains('onOAuthSuccess'));
  });

  test('用户取消：通知 H5 取消并通知页面关闭，不请求授权码', () async {
    appInfo = sampleAppInfo(extraInfo: {'autoLogin': false});
    controller.handleBridgeMessage(oauthMessage());
    await settleAsync();

    controller.onCancel();
    expect(controller.modal.value.visible, isFalse);
    expect(recorder.scripts.single, contains('onOAuthCancel'));
    expect(cancelledCount, 1);
    expect(repository.authorizeCalls, 0);
  });

  test('redirectUri 不在授权域名内：拒绝授权并回传 403，不换码', () async {
    appInfo = sampleAppInfo(extraInfo: {'webAuthDomain': 'good.com'});
    controller
        .handleBridgeMessage(oauthMessage(redirectUri: 'https://evil.com/cb'));
    await settleAsync();

    expect(repository.authorizeCalls, 0);
    expect(recorder.scripts.single, contains('onOAuthError'));
    expect(recorder.scripts.single, contains('unauthorized:evil.com'));
    expect(recorder.scripts.single, contains('"code":403'));
  });

  test('redirectUri 在授权域名内：正常授权并带上 redirectUri', () async {
    appInfo = sampleAppInfo(extraInfo: {'webAuthDomain': 'good.com'});
    String? seenRedirect;
    repository.onAuthorize = (appId, session, redirectUri) async {
      seenRedirect = redirectUri;
      return const MSXAuthorizeResult(code: 'c');
    };
    controller.handleBridgeMessage(
        oauthMessage(redirectUri: 'https://app.good.com/cb'));
    await settleAsync();
    await settleAsync();

    expect(seenRedirect, 'https://app.good.com/cb');
    expect(recorder.scripts.single, contains('onOAuthSuccess'));
  });

  test('应用配置加载失败：无论是否带 redirectUri 都失败关闭，不直接授权', () async {
    final failing = MSXWebGameOAuthController(
      repository: repository,
      getSession: () => 's',
      getAppInfo: (appId) async => throw const MSXOpenPlatformError(0, 'net'),
      texts: const FakeWebGameTexts(),
      runScript: recorder.call,
    );
    failing.handleBridgeMessage(oauthMessage(redirectUri: 'https://x.com/cb'));
    await settleAsync();
    expect(repository.authorizeCalls, 0);
    expect(recorder.scripts.last, contains('config-load-failed'));

    recorder.scripts.clear();
    failing.handleBridgeMessage(oauthMessage());
    await settleAsync();
    await settleAsync();
    expect(repository.authorizeCalls, 0);
    expect(recorder.scripts.single, contains('config-load-failed'));
    expect(recorder.scripts.single, contains('"code":403'));
  });

  group('请求身份', () {
    MSXWebGameOAuthController build(
      Future<MSXWebGameAppInfo> Function(String appId) getAppInfo,
    ) =>
        MSXWebGameOAuthController(
          repository: repository,
          getSession: () => 's',
          getAppInfo: getAppInfo,
          texts: const FakeWebGameTexts(),
          runScript: recorder.call,
        );

    test('新请求覆盖旧请求：旧请求的应用详情晚到，不会再换码或回调 H5', () async {
      final slow = Completer<MSXWebGameAppInfo>();
      final c = build(
          (appId) => appId == 'old' ? slow.future : Future.value(appInfo));
      c.handleBridgeMessage(oauthMessage(appId: 'old'));
      c.handleBridgeMessage(oauthMessage(appId: 'new'));
      await settleAsync();
      await settleAsync();
      expect(repository.authorizeCalls, 1);
      expect(recorder.scripts.single, contains('onOAuthSuccess'));

      slow.complete(appInfo);
      await settleAsync();
      await settleAsync();
      expect(repository.authorizeCalls, 1);
      expect(recorder.scripts, hasLength(1));
    });

    test('旧请求的应用详情加载失败，不会拒绝新请求', () async {
      final slow = Completer<MSXWebGameAppInfo>();
      appInfo = sampleAppInfo(extraInfo: {'autoLogin': false});
      final c = build(
          (appId) => appId == 'old' ? slow.future : Future.value(appInfo));
      c.handleBridgeMessage(oauthMessage(appId: 'old'));
      c.handleBridgeMessage(oauthMessage(appId: 'new'));
      await settleAsync();
      expect(c.modal.value.visible, isTrue);

      slow.completeError(StateError('late'));
      await settleAsync();
      expect(c.modal.value.visible, isTrue);
      expect(recorder.scripts, isEmpty);
    });

    test('换码期间用户取消：授权码返回后不再回调成功', () async {
      final code = Completer<MSXAuthorizeResult>();
      repository.onAuthorize = (appId, session, redirectUri) => code.future;
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();
      expect(repository.authorizeCalls, 1);

      controller.onCancel();
      code.complete(const MSXAuthorizeResult(code: 'late', autoLogin: true));
      await settleAsync();
      expect(recorder.scripts.single, contains('onOAuthCancel'));
      expect(recorder.scripts.join(), isNot(contains('late')));
    });

    test('控制器销毁后在途授权结果被丢弃', () async {
      final code = Completer<MSXAuthorizeResult>();
      repository.onAuthorize = (appId, session, redirectUri) => code.future;
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();

      controller.onClose();
      code.complete(const MSXAuthorizeResult(code: 'late'));
      await settleAsync();
      expect(recorder.scripts, isEmpty);
    });

    test('协议状态查询期间被新请求取代：旧请求的结果被丢弃，只有新请求会授权', () async {
      final statuses = <Completer<MSXPrivacyAgreementStatus>>[];
      appInfo = sampleAppInfo(extraInfo: {
        'privacyAgreement': {'enabled': true, 'content': 'c'},
      });
      repository.onPrivacyStatus = () {
        final c = Completer<MSXPrivacyAgreementStatus>();
        statuses.add(c);
        return c.future;
      };
      controller.handleBridgeMessage(oauthMessage(appId: 'old'));
      await settleAsync();
      await settleAsync();
      // 第二个请求在第一个协议状态查询未返回时到达。
      controller.handleBridgeMessage(oauthMessage(appId: 'new'));
      await settleAsync();
      await settleAsync();
      expect(statuses, hasLength(2));

      // 旧请求的状态晚到：既不弹协议窗，也不换码。
      statuses[0].complete(const MSXPrivacyAgreementStatus(
          appId: 'old', enabled: true, agreed: false, content: 'c'));
      await settleAsync();
      expect(controller.modal.value.visible, isFalse);
      expect(repository.authorizeCalls, 0);

      // 新请求的状态返回后正常授权，且只回调一次。
      statuses[1].complete(const MSXPrivacyAgreementStatus(
          appId: 'new', enabled: true, agreed: true));
      await settleAsync();
      await settleAsync();
      expect(repository.authorizeCalls, 1);
      expect(recorder.scripts.single, contains('onOAuthSuccess'));
    });
  });

  test('换码失败：回传服务端错误文案和状态码，弹窗关闭', () async {
    repository.onAuthorize = (appId, session, redirectUri) async =>
        throw const MSXOpenPlatformError(401, 'session expired');
    controller.handleBridgeMessage(oauthMessage());
    await settleAsync();
    await settleAsync();

    expect(controller.modal.value.visible, isFalse);
    expect(recorder.scripts.single, contains('session expired'));
    expect(recorder.scripts.single, contains('"code":401'));
  });

  test('非平台异常回传通用失败文案', () async {
    repository.onAuthorize =
        (appId, session, redirectUri) async => throw StateError('boom');
    controller.handleBridgeMessage(oauthMessage());
    await settleAsync();
    await settleAsync();
    expect(recorder.scripts.single, contains('oauth-failed'));
    expect(recorder.scripts.single, contains('"code":0'));
  });

  group('隐私协议', () {
    final privacyConfig = {
      'privacyAgreement': {
        'enabled': true,
        'title': 'cfg-title',
        'content': 'cfg-content'
      },
    };

    test('协议已同意：直接授权，不弹协议窗', () async {
      appInfo = sampleAppInfo(extraInfo: privacyConfig);
      repository.onPrivacyStatus = () async => const MSXPrivacyAgreementStatus(
          appId: 'app1', enabled: true, agreed: true);
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();

      expect(controller.modal.value.visible, isFalse);
      expect(recorder.scripts.single, contains('onOAuthSuccess'));
    });

    test('协议未同意：弹协议窗，内容以接口为准、缺失回退配置；同意后换码', () async {
      appInfo = sampleAppInfo(extraInfo: privacyConfig);
      repository.onPrivacyStatus = () async => const MSXPrivacyAgreementStatus(
          appId: 'app1',
          enabled: true,
          agreed: false,
          title: 'api-title',
          content: '');
      repository.onPrivacyAgree = () async => const MSXPrivacyAgreementStatus(
          appId: 'app1', enabled: true, agreed: true);
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();

      expect(controller.modal.value.visible, isTrue);
      expect(controller.modal.value.mode, MSXOAuthModalMode.privacy);
      final agreement =
          controller.modal.value.appInfo?.extraInfo?['privacyAgreement'] as Map;
      expect(agreement['title'], 'api-title');
      expect(agreement['content'], 'cfg-content');
      expect(repository.authorizeCalls, 0);

      await controller.onConfirm();
      expect(repository.agreeCalls, 1);
      expect(repository.authorizeCalls, 1);
      expect(controller.modal.value.visible, isFalse);
      expect(recorder.scripts.single, contains('onOAuthSuccess'));
    });

    test('协议正文为空：不展示无法阅读的协议，按失败关闭拒绝授权', () async {
      appInfo = sampleAppInfo(extraInfo: {
        'privacyAgreement': {'enabled': true, 'title': 't', 'content': '  '},
      });
      repository.onPrivacyStatus = () async => const MSXPrivacyAgreementStatus(
          appId: 'app1', enabled: true, agreed: false, content: '');
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();

      expect(controller.modal.value.visible, isFalse);
      expect(repository.authorizeCalls, 0);
      expect(recorder.scripts.single, contains('privacy-status-failed'));
      expect(recorder.scripts.single, contains('"code":403'));
    });

    test('同意协议失败：回传错误，不换码', () async {
      appInfo = sampleAppInfo(extraInfo: privacyConfig);
      repository.onPrivacyStatus = () async => const MSXPrivacyAgreementStatus(
          appId: 'app1', enabled: true, agreed: false);
      repository.onPrivacyAgree = () async => throw StateError('x');
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();

      await controller.onConfirm();
      expect(repository.authorizeCalls, 0);
      expect(recorder.scripts.single, contains('privacy-agree-failed'));
    });

    test('协议状态查询失败：拒绝授权', () async {
      appInfo = sampleAppInfo(extraInfo: privacyConfig);
      repository.onPrivacyStatus = () async => throw StateError('x');
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();

      expect(repository.authorizeCalls, 0);
      expect(recorder.scripts.single, contains('privacy-status-failed'));
      expect(recorder.scripts.single, contains('"code":403'));
    });

    test('未启用协议时不查询协议状态', () async {
      appInfo = sampleAppInfo(extraInfo: {
        'privacyAgreement': {'enabled': false},
      });
      controller.handleBridgeMessage(oauthMessage());
      await settleAsync();
      await settleAsync();
      expect(recorder.scripts.single, contains('onOAuthSuccess'));
    });
  });

  test('非 OAuth 消息被忽略', () async {
    controller.handleBridgeMessage('{"type":"other","payload":{}}');
    await settleAsync();
    expect(recorder.scripts, isEmpty);
    expect(controller.modal.value.visible, isFalse);
  });
}
