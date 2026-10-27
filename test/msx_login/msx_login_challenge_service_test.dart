import 'package:flutter_test/flutter_test.dart';
import 'package:gt4_flutter_plugin/gt4_flutter_plugin.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';

class FakeSdk implements Gt4FlutterPlugin {
  EventHandler? result;
  EventHandler? error;
  bool cancelled = false;
  bool closed = false;
  bool defer = false;
  @override
  void addEventHandler(
      {EventHandler? onResult, EventHandler? onError, EventHandler? onShow}) {
    result = onResult;
    error = onError;
  }

  @override
  void verify() {
    if (defer) return;
    if (cancelled) {
      error!({});
    } else {
      result!({'status': '1', 'result': {}});
    }
  }

  @override
  void close() {
    closed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeGt4 implements MSXGt4Utils {
  final sdk = FakeSdk();
  bool enabled = true;
  bool available = true;
  String sdkKey = 'fixture';
  bool passed = true;
  int validations = 0;
  @override
  Gt4FlutterPlugin? captcha;
  @override
  Future<MSXCaptchaModel> getCaptchaApply() async => MSXCaptchaModel(
      code: '', enabled: enabled, sdkKey: sdkKey, available: available);
  @override
  Gt4FlutterPlugin getCaptcha(String sdkKey) => sdk;
  @override
  Future<MSXAnalyzeModel?> validated2(Map<String, dynamic> data) async {
    validations++;
    return MSXAnalyzeModel.fromJson(
        {'passed': passed, 'certificate': passed ? 'fixture' : null});
  }

  @override
  void close() {
    sdk.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // 无配置不能按“后端明确关闭”放行，且加载状态必须在错误和成功后恢复。
  test('极验配置空响应和缺少 SDK key 均阻止登录', () async {
    for (final utils in [
      FakeGt4()..available = false,
      FakeGt4()..sdkKey = ''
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
  test('原 loading 仅覆盖申请和后端核验，原生挑战展示时关闭', () async {
    final utils = FakeGt4();
    final loading = <bool>[];
    final service =
        MSXLoginChallengeService(utils: utils, onLoadingChanged: loading.add);
    await service.verify();
    expect(loading, [true, false, true, false]);
    service.dispose();
  });
  test('后端核验通过才返回登录凭证，先绑定 SDK 回调再验证', () async {
    final utils = FakeGt4();
    final service = MSXLoginChallengeService(utils: utils);
    final result = await service.verify();
    expect(result?.certificate != null, isTrue);
    expect(utils.validations, 1);
    expect(utils.sdk.closed, isTrue);
    service.dispose();
  });
  test('后端核验失败不允许使用空凭证登录', () async {
    final utils = FakeGt4()..passed = false;
    expect(await MSXLoginChallengeService(utils: utils).verify(), isNull);
  });
  test('取消挑战不调用服务端核验', () async {
    final utils = FakeGt4();
    utils.sdk.cancelled = true;
    expect(await MSXLoginChallengeService(utils: utils).verify(), isNull);
    expect(utils.validations, 0);
  });
  test('后端明确关闭挑战时可继续', () async {
    final utils = FakeGt4()..enabled = false;
    expect(await MSXLoginChallengeService(utils: utils).verify(), isNotNull);
    expect(utils.validations, 0);
  });
  test('未启动挑战的页面销毁不关闭另一页的极验', () async {
    final utils = FakeGt4();
    utils.sdk.defer = true;
    final active = MSXLoginChallengeService(utils: utils);
    final inactive = MSXLoginChallengeService(utils: utils);
    final pending = active.verify();
    await Future<void>.delayed(Duration.zero);
    inactive.dispose();
    expect(utils.sdk.closed, isFalse);
    active.dispose();
    expect(await pending, isNull);
  });
  test('离开页面关闭 SDK 并停止待处理挑战', () async {
    final utils = FakeGt4();
    utils.sdk.defer = true;
    final service = MSXLoginChallengeService(utils: utils);
    final pending = service.verify();
    await Future<void>.delayed(Duration.zero);
    service.dispose();
    expect(await pending, isNull);
    expect(utils.sdk.closed, isTrue);
    expect(utils.validations, 0);
  });
}
