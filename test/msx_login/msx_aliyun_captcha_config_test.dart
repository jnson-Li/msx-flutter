import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';

void main() {
  group('MSXAliyunCaptchaConfig', () {
    test('沿用 RN 的 prefix(1rc5jje)、region(sgp) 与测试/生产默认 sceneId', () {
      final testConfig = MSXAliyunCaptchaConfig.resolve(isProduction: false);
      expect(testConfig.prefix, '1rc5jje');
      expect(testConfig.region, 'sgp');
      expect(testConfig.sceneId, 'aorlbwu10');
      expect(testConfig.isValid, isTrue);

      final prodConfig = MSXAliyunCaptchaConfig.resolve(isProduction: true);
      expect(prodConfig.prefix, '1rc5jje');
      expect(prodConfig.region, 'sgp');
      expect(prodConfig.sceneId, 'jx6dj16ih');
      expect(prodConfig.isValid, isTrue);
    });

    test('优先采用服务端 /apply?type=3 返回的非空 sceneId，空字符串回退默认配置', () {
      final fromServer = MSXAliyunCaptchaConfig.resolve(
        serverSceneId: '  server_scene_01  ',
        isProduction: false,
      );
      expect(fromServer.sceneId, 'server_scene_01');

      for (final blank in <String?>[null, '', '   ']) {
        expect(
          MSXAliyunCaptchaConfig.resolve(
            serverSceneId: blank,
            isProduction: false,
          ).sceneId,
          'aorlbwu10',
        );
        expect(
          MSXAliyunCaptchaConfig.resolve(
            serverSceneId: blank,
            isProduction: true,
          ).sceneId,
          'jx6dj16ih',
        );
      }
    });

    test('环境判定：商店包与 prd 归为生产，dev/test/pre 归为测试', () {
      expect(
        MSXAliyunCaptchaConfig.isCurrentEnvironmentProduction(
          env: MSXEnv.develop,
          appEnvMode: 'prd',
          isStorePackage: true,
        ),
        isTrue,
      );
      for (final nonProd in [MSXEnv.develop, MSXEnv.test, MSXEnv.pre]) {
        expect(
          MSXAliyunCaptchaConfig.isCurrentEnvironmentProduction(
            env: nonProd,
            appEnvMode: '',
            isStorePackage: false,
          ),
          isFalse,
        );
      }
      for (final mode in ['dev', 'develop', 'test', 'pre']) {
        expect(
          MSXAliyunCaptchaConfig.isCurrentEnvironmentProduction(
            env: MSXEnv.prd,
            appEnvMode: mode,
            isStorePackage: false,
          ),
          isFalse,
        );
      }
      expect(
        MSXAliyunCaptchaConfig.isCurrentEnvironmentProduction(
          env: MSXEnv.prd,
          appEnvMode: 'prd',
          isStorePackage: false,
        ),
        isTrue,
      );
    });
  });

  group('normalizeAliyunCaptchaLang & buildAliyunCaptchaHtml', () {
    test('语种归一化与 RN 保持一致且支持重复归一化幂等', () {
      expect(normalizeAliyunCaptchaLang('zh_CN'), 'cn');
      expect(normalizeAliyunCaptchaLang('zh-CN'), 'cn');
      expect(normalizeAliyunCaptchaLang('zh-hans'), 'cn');
      expect(normalizeAliyunCaptchaLang('cn'), 'cn');
      expect(normalizeAliyunCaptchaLang(normalizeAliyunCaptchaLang('zh_CN')),
          'cn');
      expect(normalizeAliyunCaptchaLang('zh_TW'), 'tw');
      expect(normalizeAliyunCaptchaLang('zh-tw'), 'tw');
      expect(normalizeAliyunCaptchaLang('zh_HK'), 'tw');
      expect(normalizeAliyunCaptchaLang('zh-hant'), 'tw');
      expect(normalizeAliyunCaptchaLang('tw'), 'tw');
      expect(normalizeAliyunCaptchaLang('hk'), 'tw');
      expect(normalizeAliyunCaptchaLang(normalizeAliyunCaptchaLang('zh_TW')),
          'tw');
      expect(normalizeAliyunCaptchaLang('ja-JP'), 'ja');
      expect(normalizeAliyunCaptchaLang('ko_KR'), 'ko');
      expect(normalizeAliyunCaptchaLang('ru'), 'ru');
      expect(normalizeAliyunCaptchaLang('pt-BR'), 'pt');
      expect(normalizeAliyunCaptchaLang('es-ES'), 'es');
      expect(normalizeAliyunCaptchaLang('fr'), 'fr');
      expect(normalizeAliyunCaptchaLang('de'), 'de');
      expect(normalizeAliyunCaptchaLang('vi'), 'en');
      expect(normalizeAliyunCaptchaLang('th'), 'en');
      expect(normalizeAliyunCaptchaLang(''), 'en');
      expect(normalizeAliyunCaptchaLang(null), 'en');
    });

    test('HTML 模板在加载官方脚本前注入全局配置，并启用 popup 模式与桥接缓冲', () {
      const config = MSXAliyunCaptchaConfig(
        prefix: '1rc5jje',
        region: 'sgp',
        sceneId: 'aorlbwu10',
      );
      final html = buildAliyunCaptchaHtml(
        config: config,
        language: normalizeAliyunCaptchaLang('zh_CN'),
      );
      final configIdx = html.indexOf('window.AliyunCaptchaConfig');
      final scriptIdx = html.indexOf(MSXAliyunCaptchaConfig.scriptUrl);
      expect(configIdx, isNonNegative);
      expect(scriptIdx, greaterThan(configIdx));
      expect(html, contains('region: "sgp"'));
      expect(html, contains('prefix: "1rc5jje"'));
      expect(html, contains('SceneId: "aorlbwu10"'));
      expect(html, contains("mode: 'popup'"));
      expect(html, contains('language: "cn"'));
      expect(html, contains('flutterInAppWebViewPlatformReady'));
      expect(html, contains("callHandler('msxAliyunCaptcha'"));
    });
  });

  group('MSXCaptchaCertificateTracker', () {
    test('凭证 300 秒内最多复用 2 次，用满或达到 300 秒后要求刷新', () {
      var clock = DateTime.utc(2026, 10, 31, 12, 0, 0);
      final tracker = MSXCaptchaCertificateTracker(now: () => clock);

      tracker.recordIssued('uuid-1|3');
      expect(tracker.canReuse('uuid-1|3'), isTrue);
      expect(tracker.needsRefresh('uuid-1|3'), isFalse);

      // 第 1 次核实（例如注册发码）
      expect(tracker.consumeIfReusable('uuid-1|3'), isTrue);
      expect(tracker.canReuse('uuid-1|3'), isTrue);
      expect(tracker.needsRefresh('uuid-1|3'), isFalse);

      // 第 2 次核实（例如连续跳转后的注册提交）
      clock = clock.add(const Duration(seconds: 120));
      expect(tracker.consumeIfReusable('uuid-1|3'), isTrue);
      expect(tracker.canReuse('uuid-1|3'), isFalse);
      expect(tracker.needsRefresh('uuid-1|3'), isTrue);
      expect(tracker.consumeIfReusable('uuid-1|3'), isFalse);

      // 300 秒超时边界校验
      tracker.recordIssued('uuid-2|3');
      clock = clock.add(const Duration(seconds: 299));
      expect(tracker.canReuse('uuid-2|3'), isTrue);
      clock = clock.add(const Duration(seconds: 1));
      expect(tracker.canReuse('uuid-2|3'), isFalse);
      expect(tracker.needsRefresh('uuid-2|3'), isTrue);
    });

    test('ensureTracked 不覆盖已追踪记录，invalidate 与 104/901 错误码识别准确', () {
      var clock = DateTime.utc(2026, 10, 31, 12, 0, 0);
      final tracker = MSXCaptchaCertificateTracker(now: () => clock);

      tracker.recordIssued('tracked|3');
      tracker.consumeOnSubmit('tracked|3');
      tracker.consumeOnSubmit('tracked|3');
      expect(tracker.needsRefresh('tracked|3'), isTrue);

      // 已耗尽凭证再次传入 ensureTracked 不能被误恢复为可用
      tracker.ensureTracked('tracked|3', remainingUses: 1);
      expect(tracker.canReuse('tracked|3'), isFalse);
      expect(tracker.needsRefresh('tracked|3'), isTrue);

      // 未登记凭证通过 ensureTracked 初始化 1 次剩余额度
      tracker.ensureTracked('untracked|3', remainingUses: 1);
      expect(tracker.canReuse('untracked|3'), isTrue);
      tracker.invalidate('untracked|3');
      expect(tracker.canReuse('untracked|3'), isFalse);
      expect(tracker.needsRefresh('untracked|3'), isTrue);

      final jc3Error104 = MSXJCBizError.jc3(
        requestOptions: RequestOptions(path: '/reg'),
        code: '104',
        ma: const [],
        reason: 'captcha invalid',
      );
      final jc4Error104 = MSXJCBizError.jc4(
        requestOptions: RequestOptions(path: '/login'),
        code: '1',
        mc: '104',
        ma: const [],
      );
      final error901 = MSXJCBizError.jc3(
        requestOptions: RequestOptions(path: '/login'),
        code: '901',
        ma: const [],
        reason: 'captcha service unavailable',
      );
      final otherError = MSXJCBizError.jc3(
        requestOptions: RequestOptions(path: '/login'),
        code: '1200',
        ma: const [],
        reason: 'account disabled',
      );

      expect(MSXCaptchaCertificateTracker.isCaptchaInvalidError(jc3Error104),
          isTrue);
      expect(MSXCaptchaCertificateTracker.isCaptchaInvalidError(jc4Error104),
          isTrue);
      expect(MSXCaptchaCertificateTracker.isCaptchaInvalidError(otherError),
          isFalse);
      expect(
          MSXCaptchaCertificateTracker.isCaptchaInvalidError(StateError('x')),
          isFalse);
      expect(
          MSXCaptchaCertificateTracker.isCaptchaServiceError(error901), isTrue);
      expect(MSXCaptchaCertificateTracker.isCaptchaServiceError(jc3Error104),
          isFalse);
    });
  });
}
