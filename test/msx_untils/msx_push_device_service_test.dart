import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_push_device_service.dart';
import 'package:msx/msx_user_center/msx_widget/msx_personal_data_tab_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'obtainRegistrationId polls MethodChannel until non-empty and caches result',
      () async {
    const channel = MethodChannel('msx/push');
    var calls = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getRegistrationId');
      calls++;
      return calls < 3 ? '' : 'reg-1001';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final registered = <Map<String, String>>[];
    final service = MSXPushDeviceService(
      retryInterval: Duration.zero,
      maxRetries: 5,
      resolveLanguage: () => 'zh-Hans',
      resolveAppVersion: () async => '1.10.1',
      resolveUserId: () => null,
      registerDevice: ({
        required registrationId,
        required language,
        required appVersion,
      }) async {
        registered.add({
          'registrationId': registrationId,
          'language': language,
          'appVersion': appVersion,
        });
      },
    );

    expect(await service.syncDevice(), isTrue);
    expect(calls, 3);
    expect(registered, [
      {
        'registrationId': 'reg-1001',
        'language': 'zh-Hans',
        'appVersion': '1.10.1',
      }
    ]);

    // 同一签名不重复调用注册接口
    expect(await service.syncDevice(), isTrue);
    expect(registered, hasLength(1));
  });

  test('登录态变化、语言切换与退出解绑按契约同步并透传鉴权头', () async {
    String? currentUserId;
    var currentLang = 'en';
    final registered = <Map<String, String>>[];
    final unregistered = <Map<String, Object?>>[];

    final service = MSXPushDeviceService(
      fetchRegistrationId: () async => 'reg-2002',
      retryInterval: Duration.zero,
      resolveLanguage: () => currentLang,
      resolveAppVersion: () async => '1.10.1',
      resolveUserId: () => currentUserId,
      registerDevice: ({
        required registrationId,
        required language,
        required appVersion,
      }) async {
        registered.add({
          'registrationId': registrationId,
          'language': language,
          'appVersion': appVersion,
          'userId': currentUserId ?? '',
        });
      },
      unregisterDevice: ({required registrationId, headers}) async {
        unregistered.add({
          'registrationId': registrationId,
          'headers': headers,
        });
      },
    );

    // 1. 匿名启动注册
    await service.syncDevice();
    expect(registered.last['userId'], '');

    // 2. 登录成功后关联用户重绑
    currentUserId = '88001';
    await service.syncDevice(force: true);
    expect(registered, hasLength(2));
    expect(registered.last['userId'], '88001');

    // 3. 切换语言同步
    currentLang = 'zh-Hant';
    await service.syncDevice(force: true, languageOverride: 'zh-Hant');
    expect(registered, hasLength(3));
    expect(registered.last['language'], 'zh-Hant');

    // 4. 退出登录解绑并携带退出前 Token
    expect(await service.unbindDevice(authorizationToken: 'tok-xyz'), isTrue);
    expect(unregistered, [
      {
        'registrationId': 'reg-2002',
        'headers': {'Authorization': 'Bearer tok-xyz'},
      }
    ]);

    // 5. 解绑后再次同步会重新触发注册
    currentUserId = null;
    await service.syncDevice();
    expect(registered, hasLength(4));
  });

  test('退出登录先解绑推送设备再调用退出接口与本地清理', () async {
    final steps = <String>[];

    await MSX_PersonalDataTabPageState.executeLogoutSequence(
      unbindDevice: () async {
        steps.add('unbindDevice');
        return true;
      },
      doLoginOut: () async {
        steps.add('doLoginOut');
        return true;
      },
      clearLocalSession: () async {
        steps.add('clearLocalSession');
      },
    );

    expect(steps, ['unbindDevice', 'doLoginOut', 'clearLocalSession']);
  });

  test('设备解绑异常时不阻塞退出登录接口', () async {
    final steps = <String>[];

    await MSX_PersonalDataTabPageState.executeLogoutSequence(
      unbindDevice: () async {
        steps.add('unbindDevice');
        throw StateError('network error');
      },
      doLoginOut: () async {
        steps.add('doLoginOut');
        return true;
      },
      clearLocalSession: () async {
        steps.add('clearLocalSession');
      },
    );

    expect(steps, ['unbindDevice', 'doLoginOut', 'clearLocalSession']);
  });
}
