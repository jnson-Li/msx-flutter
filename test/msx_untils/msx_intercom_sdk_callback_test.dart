import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:intercom_flutter/intercom_flutter.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('identified user nickname reaches the native standard name field',
      () async {
    // 从实际用户模型经会话资料到插件通道，确认昵称不会误写为自定义属性或用户名。
    const channel = MethodChannel('maido.io/intercom');
    final updates = <Map<dynamic, dynamic>>[];
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'updateUser') {
        updates.add(Map<dynamic, dynamic>.from(call.arguments as Map));
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final user = MSXUserInfoModel()
      ..userId = 123
      ..nickName = ' Test nickname '
      ..userName = 'account-label';
    final service = MSXIntercomService(
        fetchServiceToken: () async => 'mock.payload.signature');
    await service.showCustomerService(
        isLoggedIn: true,
        userId: '123',
        language: 'en',
        profile: MSXIntercomProfile.current(user));
    expect(calls, contains('loginIdentifiedUserWithUserId'));
    expect(calls, isNot(contains('loginUnidentifiedUser')));
    final update = updates.singleWhere((value) => value['name'] != null);
    expect(update['name'], 'Test nickname');
    expect(update['customAttributes'], isNull);
  });
  test('anonymous native update uses default fields without custom attributes',
      () async {
    // 验证原生上传参数只使用默认资料字段，匿名资料更新不偷偷设置登录主键。
    const channel = MethodChannel('maido.io/intercom');
    final updates = <Map<dynamic, dynamic>>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'updateUser') {
        updates.add(Map<dynamic, dynamic>.from(call.arguments as Map));
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final service = MSXIntercomService(fetchServiceToken: () async => null);
    await service.showCustomerService(
        isLoggedIn: true,
        userId: 'test-user',
        language: 'en',
        profile: MSXIntercomProfile(
            userId: 'test-user',
            accountId: 'test-account',
            name: 'Test',
            email: 'test@example.test',
            attributes: {'device_model': 'test-model'}));
    final profile = updates.singleWhere((value) => value['email'] != null);
    expect(profile['name'], 'Test');
    expect(profile['email'], 'test@example.test');
    expect(profile['userId'], isNull);
    expect(updates.every((value) => value['customAttributes'] == null), isTrue);
  });
  test('callback failure must fail even when plugin Future completes',
      () async {
    await expectLater(intercomCheckedCall((callback) async {
      callback.onFailure!(IntercomError(400, 'mock failure'));
    }), throwsA(isA<MSXIntercomSdkException>()));
    await intercomCheckedCall((callback) async => callback.onSuccess!());
  });
  test('missing callback is not a successful login', () async {
    await expectLater(intercomCheckedCall((callback) async {}),
        throwsA(isA<MSXIntercomSdkException>()));
  });
  test(
      'native authentication code and safe category survive callback conversion',
      () async {
    // 只保留错误码和固定分类，不能把错误描述中的身份或凭据带入日志。
    await expectLater(intercomCheckedCall((callback) async {
      callback.onFailure!(
          IntercomError(401, 'JWT identity mismatch mock-sensitive-payload'));
    }),
        throwsA(isA<MSXIntercomSdkException>()
            .having((error) => error.code, 'code', 401)
            .having((error) => error.reason, 'reason', 'identity_mismatch')));
  });
  test('native plugin login failure does not mark an identified session',
      () async {
    const channel = MethodChannel('maido.io/intercom');
    final events = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      events.add(call.method);
      if (call.method == 'loginIdentifiedUserWithUserId') {
        throw PlatformException(
            code: '400', message: 'mock authentication failure');
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final service = MSXIntercomService(
        fetchServiceToken: () async => 'mock.payload.signature');
    await service.showCustomerService(
        isLoggedIn: true, userId: 'test-user', language: 'en');
    expect(events, contains('loginUnidentifiedUser'));
    expect(events.last, 'displayMessages');
  });
}
