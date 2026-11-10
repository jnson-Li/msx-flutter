import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_qr_login_authorize.dart';

void main() {
  // 记录授权结果走向：继续登录（携带私钥）或进入失败页
  late List<String> events;

  setUp(() => events = []);

  Future<void> run(
    Future<MSXQrLoginPrivateKey?> Function() authorize, {
    bool active = true,
  }) {
    return msxAuthorizeQrLogin(
      authorize: authorize,
      isActive: () => active,
      onAuthorized: (value) => events.add('authorized:${value.qrKey}'),
      onFailed: () => events.add('failed'),
    );
  }

  group('扫码登录获取私钥', () {
    test('返回私钥时继续登录', () async {
      await run(() async =>
          MSXQrLoginPrivateKey(qrKey: 'qr-key', privateKey: 'private-key'));

      expect(events, ['authorized:qr-key']);
    });

    test('服务端成功响应但未返回私钥时进入失败页', () async {
      await run(() async => null);

      expect(events, ['failed']);
    });

    test('请求异常时进入失败页', () async {
      await run(() async => throw Exception('network'));

      expect(events, ['failed']);
    });

    test('请求返回时页面已销毁则不触发任何跳转', () async {
      await run(() async => null, active: false);
      await run(() async => throw Exception('network'), active: false);
      await run(
        () async => MSXQrLoginPrivateKey(qrKey: 'qr-key'),
        active: false,
      );

      expect(events, isEmpty);
    });
  });
}
