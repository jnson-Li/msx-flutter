import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_controller.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_domain_selector.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_link_policy.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';

import 'web_game_test_support.dart';

MSXWebGameController buildController({
  required StubOpenPlatformRepository repository,
  String appId = 'app1',
  String? uri,
  String? title,
  String? theme,
  bool production = false,
  String? appTheme = 'dark',
  ScriptRecorder? recorder,
}) {
  final controller = MSXWebGameController(
    appId: appId,
    paramUri: uri,
    paramTitle: title,
    paramTheme: theme,
    texts: const FakeWebGameTexts(),
    repository: repository,
    domainSelector: MSXWebGameDomainSelector(
      probe: (base) async => base.contains('msxmfed') ? 1 : 9,
      isProduction: () => production,
      openPlatformBaseUrl: () => 'https://test.test9529.xyz/open-api-dev',
    ),
    languageId: () => 'zh',
    appUserTheme: () => appTheme,
    getSession: () => 'session-token',
  );
  if (recorder != null) controller.scriptRunner = recorder.call;
  return controller;
}

void main() {
  late StubOpenPlatformRepository repository;

  setUp(() {
    repository = StubOpenPlatformRepository();
  });

  test('缺少 appId：直接提示，不请求应用详情', () async {
    repository.onFetchAppDetail = (id) async => fail('不应请求应用详情');
    final controller = buildController(repository: repository, appId: '');
    await controller.load();
    expect(controller.loadError.value, MSXWebGameLoadError.missingAppId);
    expect(controller.h5Uri.value, isNull);
  });

  test('路由 uri 优先于应用配置，追加 language/theme/t，标题优先使用路由参数', () async {
    repository.onFetchAppDetail = (id) async => sampleAppInfo(extraInfo: {
          'webUrl': 'https://cfg.com/',
        });
    final controller = buildController(
      repository: repository,
      uri: 'https://route.com/home',
      title: ' 我的量化 ',
    );
    await controller.load();

    final uri = Uri.parse(controller.h5Uri.value!);
    expect(uri.host, 'route.com');
    expect(uri.queryParameters['language'], 'zh');
    expect(uri.queryParameters['theme'], 'dark');
    expect(int.tryParse(uri.queryParameters['t'] ?? ''), isNotNull);
    expect(controller.title.value, '我的量化');
    expect(controller.loadState.value, MSXWebGameLoadState.ready);
    expect(controller.loading.value, isFalse);
  });

  test('未传 uri 时使用应用配置地址，未传标题时使用应用名', () async {
    repository.onFetchAppDetail = (id) async =>
        sampleAppInfo(extraInfo: {'webUrl': 'https://cfg.com/p?a=1'});
    final controller = buildController(repository: repository);
    await controller.load();
    expect(controller.h5Uri.value,
        startsWith('https://cfg.com/p?a=1&language=zh'));
    expect(controller.title.value, 'Quant');
  });

  test('应用未配置 H5 地址：提示缺少地址', () async {
    repository.onFetchAppDetail = (id) async => sampleAppInfo();
    final controller = buildController(repository: repository);
    await controller.load();
    expect(controller.loadError.value, MSXWebGameLoadError.missingH5Url);
    expect(controller.h5Uri.value, isNull);
  });

  test('应用详情请求失败：提示加载失败并结束 loading', () async {
    repository.onFetchAppDetail =
        (id) async => throw const MSXOpenPlatformError(0, 'net');
    final controller = buildController(repository: repository);
    await controller.load();
    expect(controller.loadError.value, MSXWebGameLoadError.loadAppFailed);
    expect(controller.loading.value, isFalse);
  });

  test('地址不在授权域名内：拦截且不加载，并记录被拦截的主机名', () async {
    repository.onFetchAppDetail =
        (id) async => sampleAppInfo(extraInfo: {'webAuthDomain': 'good.com'});
    final controller = buildController(
      repository: repository,
      uri: 'https://evil.com/x',
    );
    await controller.load();

    expect(controller.loadState.value, MSXWebGameLoadState.blocked);
    expect(controller.blockError.value?.error,
        MSXWebAuthDomainError.domainUnauthorized);
    expect(controller.blockError.value?.hostname, 'evil.com');
  });

  test('地址在授权域名（含子域）内：放行', () async {
    repository.onFetchAppDetail =
        (id) async => sampleAppInfo(extraInfo: {'webAuthDomain': 'good.com'});
    final controller = buildController(
      repository: repository,
      uri: 'https://app.good.com/x',
    );
    await controller.load();
    expect(controller.loadState.value, MSXWebGameLoadState.ready);
    expect(controller.webAuthDomain, 'good.com');
  });

  test('正式环境镜像改写：原地址通过白名单即放行，镜像 host 计入导航边界', () async {
    repository.onFetchAppDetail = (id) async => sampleAppInfo(extraInfo: {
          'webUrl': 'https://agent.quantpic.com/',
          'webAuthDomain': 'agent.quantpic.com',
        });
    final controller =
        buildController(repository: repository, production: true);
    await controller.load();

    expect(controller.h5Uri.value, startsWith('https://agent.msxmfed.click/'));
    expect(controller.loadState.value, MSXWebGameLoadState.ready);
    expect(controller.navigationAuthDomain,
        'agent.quantpic.com,agent.msxmfed.click');
  });

  test('镜像改写不会放行不在白名单内的原地址', () async {
    repository.onFetchAppDetail = (id) async => sampleAppInfo(extraInfo: {
          'webUrl': 'https://agent.quantpic.com/',
          'webAuthDomain': 'other.com',
        });
    final controller =
        buildController(repository: repository, production: true);
    await controller.load();

    expect(controller.loadState.value, MSXWebGameLoadState.blocked);
    expect(controller.blockError.value?.hostname, 'agent.quantpic.com');
  });

  test('主框架加载失败后重新加载：丢弃失效镜像并重新选择', () async {
    repository.onFetchAppDetail = (id) async =>
        sampleAppInfo(extraInfo: {'webUrl': 'https://agent.quantpic.com/'});
    var msxmfedDown = false;
    final controller = MSXWebGameController(
      appId: 'app1',
      texts: const FakeWebGameTexts(),
      repository: repository,
      domainSelector: MSXWebGameDomainSelector(
        probe: (base) async {
          if (base.contains('msxmfed') && msxmfedDown) {
            throw StateError('down');
          }
          return base.contains('msxmfed') ? 1 : 9;
        },
        isProduction: () => true,
        openPlatformBaseUrl: () => 'https://test.test9529.xyz/open-api-dev',
      ),
      languageId: () => 'en',
      appUserTheme: () => 'dark',
      getSession: () => 's',
    );
    await controller.load();
    expect(controller.h5Uri.value, startsWith('https://agent.msxmfed.click/'));

    msxmfedDown = true;
    controller.onWebLoadEnd();
    await controller.reloadAfterFailure();

    expect(controller.h5Uri.value, startsWith('https://agent.msxnpci.click/'));
    expect(controller.initialLoadDone.value, isFalse);
    expect(controller.loadState.value, MSXWebGameLoadState.ready);
  });

  test('未配置 webAuthDomain：与 RN 一致不限制导航，http(s) 链接留在 WebView', () async {
    repository.onFetchAppDetail =
        (id) async => sampleAppInfo(extraInfo: {'webUrl': 'https://cfg.com/g'});
    final controller = buildController(repository: repository);
    await controller.load();

    expect(controller.navigationAuthDomain, isNull);
    expect(
        resolveLinkNavigationAction(
                'https://third.party/x', controller.navigationAuthDomain)
            .action,
        MSXLinkNavigationAction.allow);
  });

  test('主题：优先 App 主题；应用配置 preferAppTheme=false 时使用应用主题', () async {
    repository.onFetchAppDetail = (id) async => sampleAppInfo(extraInfo: {
          'webUrl': 'https://cfg.com/',
          'preferAppTheme': false,
          'theme': 'light',
        });
    final controller =
        buildController(repository: repository, appTheme: 'dark');
    await controller.load();
    expect(controller.displayTheme, 'light');
    expect(
        Uri.parse(controller.h5Uri.value!).queryParameters['theme'], 'light');

    repository.onFetchAppDetail =
        (id) async => sampleAppInfo(extraInfo: {'webUrl': 'https://cfg.com/'});
    final preferApp =
        buildController(repository: repository, appTheme: 'light');
    await preferApp.load();
    expect(preferApp.displayTheme, 'light');
  });

  test('较新的加载结果不会被先发出的旧请求覆盖', () async {
    var call = 0;
    repository.onFetchAppDetail = (id) async {
      call++;
      final current = call;
      if (current == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
      return sampleAppInfo(extraInfo: {'webUrl': 'https://v$current.com/'});
    };
    final controller = buildController(repository: repository);
    final first = controller.load();
    final second = controller.load();
    await Future.wait([first, second]);
    expect(controller.h5Uri.value, startsWith('https://v2.com/'));
  });

  test('首次加载遮罩：首次加载结束后 H5 内部跳转不再显示', () async {
    repository.onFetchAppDetail =
        (id) async => sampleAppInfo(extraInfo: {'webUrl': 'https://cfg.com/'});
    final controller = buildController(repository: repository);
    await controller.load();
    expect(controller.showLoading, isTrue);
    controller.onWebLoadEnd();
    expect(controller.showLoading, isFalse);
    controller.onWebLoadStart();
    expect(controller.showLoading, isFalse);
  });

  group('JSBridge 分发', () {
    const url = 'https://cfg.com/';
    const ready =
        '{"type":"firstScreenReady","document":"[\\"https://cfg.com/\\",123]"}';

    test('首屏信号只在入口检查及主文档开始后提前关闭遮罩', () async {
      repository.onFetchAppDetail =
          (id) async => sampleAppInfo(extraInfo: {'webUrl': url});
      final controller = buildController(repository: repository);
      addTearDown(controller.onClose);
      await controller.onBridgeMessage(ready,
          checkCurrentDocument: (_) async => fail('入口检查时不得验证'));
      expect(controller.showLoading, isTrue);

      await controller.load();
      await controller.onBridgeMessage(ready,
          checkCurrentDocument: (_) async => fail('主文档未开始时不得验证'));
      controller.onWebLoadStart(url: url);
      await controller.onBridgeMessage(ready,
          checkCurrentDocument: (script) async {
        expect(script, contains('performance.timeOrigin'));
        expect(script, contains(url));
        return true;
      });
      expect(controller.showLoading, isFalse);

      controller.onWebLoadEnd(url: url);
      controller.onWebLoadStart(url: url);
      expect(controller.showLoading, isFalse);
    });

    test('不匹配和同 URL 重新导航前的信号均不撤罩，加载结束仍兜底', () async {
      repository.onFetchAppDetail =
          (id) async => sampleAppInfo(extraInfo: {'webUrl': url});
      final controller = buildController(repository: repository);
      addTearDown(controller.onClose);
      await controller.load();
      controller.onWebLoadStart(url: url);
      await controller.onBridgeMessage(ready,
          checkCurrentDocument: (_) async => false);
      expect(controller.showLoading, isTrue);

      final check = Completer<bool>();
      final pending = controller.onBridgeMessage(ready,
          checkCurrentDocument: (_) => check.future);
      controller.onWebLoadStart(url: url);
      check.complete(true);
      await pending;
      expect(controller.showLoading, isTrue);

      controller.onWebLoadEnd(url: url);
      expect(controller.showLoading, isFalse);
    });

    test('保存图片消息只交给保存处理器，不进入授权和划转', () async {
      final saved = <String>[];
      final controller = buildController(repository: repository);
      controller.saveImageHandler = (params) async => saved.add(params.dataUrl);
      repository.onFetchAppDetail = (id) async => fail('不应处理授权');

      await controller.onBridgeMessage(jsonEncode({
        'action': 'SAVE_IMAGE',
        'params': {'dataUrl': 'data:image/png;base64,AAA'},
      }));
      expect(saved, ['data:image/png;base64,AAA']);
      expect(controller.transfer.modal.value.visible, isFalse);
    });

    test('划转消息进入划转流程，回调通过页面注入的脚本执行器发给 H5', () async {
      final recorder = ScriptRecorder();
      final controller =
          buildController(repository: repository, recorder: recorder);
      repository.onPrecheck = (request) async => const MSXTransferPrecheck(
            coreBalance: '1',
            securityVerification: MSXSecurityVerification(),
            canConfirm: true,
          );
      final message = jsonEncode({
        'type': 'requestTransferAuth',
        'payload': {
          'type': 'deposit',
          'appId': 'app1',
          'openId': 'o1',
          'outOrderNo': 'n1',
          'amount': '1',
          'asset': 'USDT',
        },
      });
      await controller.onBridgeMessage(message);
      await settleAsync();
      expect(controller.transfer.modal.value.visible, isTrue);

      // 同一订单再次提交：回传 429 给 H5。
      await controller.onBridgeMessage(message);
      expect(recorder.scripts.single, contains('"code":429'));
    });

    test('H5 为其他 appId 发起授权：不覆盖当前打开应用的详情', () async {
      final controller = buildController(repository: repository);
      repository.onFetchAppDetail = (id) async => MSXWebGameAppInfo(
            appId: id,
            name: id == 'app1' ? 'Opened' : 'Other',
            extraInfo: {'webUrl': 'https://cfg.com/', 'autoLogin': false},
          );
      await controller.load();
      expect(controller.appInfo.value?.appId, 'app1');

      await controller.onBridgeMessage(jsonEncode({
        'type': 'requestOAuth',
        'payload': {'appId': 'other'},
      }));
      await settleAsync();

      expect(controller.oauth.modal.value.appInfo?.appId, 'other');
      expect(controller.appInfo.value?.appId, 'app1');
      expect(controller.appInfo.value?.name, 'Opened');
    });

    test('OAuth 取消后通知页面关闭', () async {
      var closed = 0;
      final controller = MSXWebGameController(
        appId: 'app1',
        texts: const FakeWebGameTexts(),
        repository: repository,
        languageId: () => 'en',
        appUserTheme: () => 'dark',
        getSession: () => 's',
        onClosePage: () => closed++,
      );
      repository.onFetchAppDetail =
          (id) async => sampleAppInfo(extraInfo: {'autoLogin': false});
      await controller.onBridgeMessage(jsonEncode({
        'type': 'requestOAuth',
        'payload': {'appId': 'app1'},
      }));
      await settleAsync();
      expect(controller.oauth.modal.value.visible, isTrue);
      expect(controller.oauth.modal.value.appInfo?.permissions,
          ['perm-openid', 'perm-privacy']);

      controller.oauth.onCancel();
      expect(closed, 1);
    });
  });
}
