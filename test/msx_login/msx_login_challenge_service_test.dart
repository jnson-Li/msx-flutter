import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_overlay.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';

class FakeAliyunSession implements MSXAliyunCaptchaSession {
  bool cancelled = false;
  bool closed = false;
  bool defer = false;
  String verifyParam = 'aliyun-verify-param-fixture';
  Completer<String?>? _pending;

  @override
  Future<String?> verify() {
    if (defer) {
      _pending = Completer<String?>();
      return _pending!.future;
    }
    if (cancelled) {
      return Future<String?>.value(null);
    }
    return Future<String?>.value(verifyParam);
  }

  @override
  void close() {
    closed = true;
    if (_pending != null && !_pending!.isCompleted) {
      _pending!.complete(null);
    }
  }
}

class FakeCaptchaUtils implements MSXGt4Utils {
  final session = FakeAliyunSession();
  bool enabled = true;
  bool available = true;
  String serverSceneId = 'aorlbwu10';
  MSXAliyunCaptchaConfig? configOverride;
  MSXAliyunCaptchaConfig? lastSessionConfig;
  Map<String, dynamic>? lastValidatedPayload;
  bool passed = true;
  String? certificate = 'fixture-uuid|3';
  int validations = 0;

  @override
  Future<MSXCaptchaModel> getCaptchaApply({String? bizType}) async =>
      MSXCaptchaModel(
        code: '',
        enabled: enabled,
        sceneId: serverSceneId,
        available: available,
      );

  @override
  MSXAliyunCaptchaConfig resolveConfig({String? serverSceneId}) =>
      configOverride ??
      MSXAliyunCaptchaConfig.resolve(
        serverSceneId: serverSceneId,
        isProduction: false,
      );

  @override
  MSXAliyunCaptchaSession createSession(MSXAliyunCaptchaConfig config) {
    lastSessionConfig = config;
    return session;
  }

  @override
  Future<MSXAnalyzeModel?> validated2(Map<String, dynamic> data) async {
    validations++;
    lastValidatedPayload = Map<String, dynamic>.from(data);
    return MSXAnalyzeModel.fromJson({
      'passed': passed,
      'certificate': passed ? certificate : null,
    });
  }

  @override
  void close() {
    session.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    MSXCaptchaCertificateTracker.instance.clear();
  });

  // 无配置或配置残缺不能按“后端明确关闭”放行，且加载状态必须在错误和成功后恢复。
  test('阿里云人机验证配置空响应或配置残缺均阻止继续并恢复 loading', () async {
    for (final utils in [
      FakeCaptchaUtils()..available = false,
      FakeCaptchaUtils()
        ..configOverride = const MSXAliyunCaptchaConfig(
          prefix: '1rc5jje',
          region: 'sgp',
          sceneId: '',
        ),
    ]) {
      final loading = <bool>[];
      final service =
          MSXLoginChallengeService(utils: utils, onLoadingChanged: loading.add);
      await expectLater(service.verify(), throwsStateError);
      expect(utils.validations, 0);
      expect(loading, [true, false]);
      service.dispose();
    }
  });

  test('服务端未返回 sceneId 时自动回退客户端默认测试 sceneId(aorlbwu10)', () async {
    final utils = FakeCaptchaUtils()..serverSceneId = '';
    final service = MSXLoginChallengeService(utils: utils);
    final result = await service.verify();
    expect(result?.certificate, 'fixture-uuid|3');
    expect(utils.lastSessionConfig?.prefix, '1rc5jje');
    expect(utils.lastSessionConfig?.region, 'sgp');
    expect(utils.lastSessionConfig?.sceneId, 'aorlbwu10');
    service.dispose();
  });

  test('loading 仅覆盖 apply 与 validateV2 阶段，弹窗交互期间关闭', () async {
    final utils = FakeCaptchaUtils();
    final loading = <bool>[];
    final service =
        MSXLoginChallengeService(utils: utils, onLoadingChanged: loading.add);
    await service.verify();
    expect(loading, [true, false, true, false]);
    service.dispose();
  });

  test('核验通过提交 captchaVerifyParam，返回凭证并纳入 300s/2 次追踪', () async {
    final utils = FakeCaptchaUtils();
    final service = MSXLoginChallengeService(utils: utils);
    final result = await service.verify();
    expect(result?.certificate, 'fixture-uuid|3');
    expect(utils.validations, 1);
    expect(utils.lastValidatedPayload, {
      'captchaVerifyParam': 'aliyun-verify-param-fixture',
    });
    expect(
      MSXCaptchaCertificateTracker.instance.canReuse('fixture-uuid|3'),
      isTrue,
    );
    expect(utils.session.closed, isTrue);
    service.dispose();
  });

  test('后端核验未通过或缺少 certificate 时不允许使用空凭证继续', () async {
    final failedUtils = FakeCaptchaUtils()..passed = false;
    expect(await MSXLoginChallengeService(utils: failedUtils).verify(), isNull);

    final emptyCertUtils = FakeCaptchaUtils()..certificate = '';
    expect(
        await MSXLoginChallengeService(utils: emptyCertUtils).verify(), isNull);
  });

  test('用户取消阿里云弹窗时不调用服务端 validateV2', () async {
    final utils = FakeCaptchaUtils();
    utils.session.cancelled = true;
    expect(await MSXLoginChallengeService(utils: utils).verify(), isNull);
    expect(utils.validations, 0);
  });

  test('后端明确关闭人机验证(enabled=false)时返回空凭证挑战放行', () async {
    final utils = FakeCaptchaUtils()..enabled = false;
    final result = await MSXLoginChallengeService(utils: utils).verify();
    expect(result, isNotNull);
    expect(result?.certificate, isNull);
    expect(utils.validations, 0);
  });

  test('未启动挑战的页面销毁不会误关另一页正在展示的阿里云验证码', () async {
    final utils = FakeCaptchaUtils();
    utils.session.defer = true;
    final active = MSXLoginChallengeService(utils: utils);
    final inactive = MSXLoginChallengeService(utils: utils);
    final pending = active.verify();
    await Future<void>.delayed(Duration.zero);
    inactive.dispose();
    expect(utils.session.closed, isFalse);
    active.dispose();
    expect(await pending, isNull);
  });

  test('离开页面立即关闭当前会话并结束挂起等待', () async {
    final utils = FakeCaptchaUtils();
    utils.session.defer = true;
    final service = MSXLoginChallengeService(utils: utils);
    final pending = service.verify();
    await Future<void>.delayed(Duration.zero);
    service.dispose();
    expect(await pending, isNull);
    expect(utils.session.closed, isTrue);
    expect(utils.validations, 0);
  });
}
