import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  group('MSXIntercomService', () {
    // 控制异步完成顺序，重现昵称在凭据请求期间或客服打开之后才返回的场景。
    test('reads latest nickname after credential request instead of entry snapshot', () async {
      final gateway = _FakeIntercomGateway();
      final token = Completer<String?>();
      final requested = Completer<void>();
      var latest = MSXIntercomProfile(userId: 'user-1');
      final service = MSXIntercomService(
        gateway: gateway,
        currentUserId: () => 'user-1',
        currentProfile: () => latest,
        fetchServiceToken: () {
          requested.complete();
          return token.future;
        },
      );
      final opening = service.showCustomerService(isLoggedIn: true,
          userId: 'user-1', language: 'en', profile: latest);
      await requested.future;
      latest = MSXIntercomProfile(userId: 'user-1', name: 'Loaded nickname');
      token.complete('mock.payload.signature');
      await opening;
      expect(gateway.profiles.single.name, 'Loaded nickname');
    });

    test('late nickname refresh reuses session and avoids redundant updates', () async {
      final gateway = _FakeIntercomGateway();
      var latest = MSXIntercomProfile(userId: 'user-1');
      final service = MSXIntercomService(gateway: gateway,
          currentUserId: () => 'user-1', currentProfile: () => latest,
          fetchServiceToken: () async => 'mock.payload.signature');
      await service.refreshProfile();
      expect(gateway.events, isEmpty);
      await service.showCustomerService(isLoggedIn: true,
          userId: 'user-1', language: 'en', profile: latest);
      expect(gateway.profiles.single.name, isNull);
      gateway.events.clear();
      latest = MSXIntercomProfile(userId: 'user-1', name: 'Loaded nickname');
      await service.refreshProfile();
      await service.refreshProfile();
      expect(gateway.events, ['profile']);
      expect(gateway.profiles.last.name, 'Loaded nickname');
    });

    test('profile refresh skips logged-out and switched accounts', () async {
      final gateway = _FakeIntercomGateway();
      String? owner = 'user-1';
      var latest = MSXIntercomProfile(userId: owner, name: 'First');
      final service = MSXIntercomService(gateway: gateway,
          currentUserId: () => owner, currentProfile: () => latest,
          fetchServiceToken: () async => 'mock.payload.signature');
      await service.showCustomerService(isLoggedIn: true,
          userId: owner, language: 'en', profile: latest);
      gateway.events.clear();
      owner = 'user-2';
      latest = MSXIntercomProfile(userId: owner, name: 'Second');
      await service.refreshProfile();
      expect(gateway.events, isEmpty);
      await service.showCustomerService(isLoggedIn: true,
          userId: owner, language: 'en', profile: latest);
      expect(gateway.profiles.last.name, 'Second');
      await service.clearSession();
      owner = null;
      gateway.events.clear();
      await service.refreshProfile();
      await service.showCustomerService(isLoggedIn: false,
          language: 'en', profile: latest);
      expect(gateway.profiles.last.name, isNull);
    });

    test('logout invalidates a queued nickname update before it reaches SDK', () async {
      final gateway = _FakeIntercomGateway();
      String? owner = 'user-1';
      var latest = MSXIntercomProfile(userId: owner);
      final service = MSXIntercomService(gateway: gateway,
          currentUserId: () => owner, currentProfile: () => latest,
          fetchServiceToken: () async => 'mock.payload.signature');
      await service.showCustomerService(isLoggedIn: true,
          userId: owner, language: 'en');
      gateway.events.clear();
      latest = MSXIntercomProfile(userId: owner, name: 'Late nickname');
      final refreshing = service.refreshProfile();
      final clearing = service.clearSession();
      owner = null;
      await Future.wait([refreshing, clearing]);
      expect(gateway.events, ['initialize', 'logout']);
      expect(gateway.profiles.single.name, isNull);
    });

    test('failed late profile update retries on next refresh', () async {
      final gateway = _FakeIntercomGateway();
      var latest = MSXIntercomProfile(userId: 'user-1');
      final service = MSXIntercomService(gateway: gateway,
          currentUserId: () => 'user-1', currentProfile: () => latest,
          fetchServiceToken: () async => 'mock.payload.signature');
      await service.showCustomerService(isLoggedIn: true,
          userId: 'user-1', language: 'en', profile: latest);
      latest = MSXIntercomProfile(userId: 'user-1', name: 'Updated nickname');
      gateway.failUpdate = true;
      await service.refreshProfile();
      expect(gateway.profiles, hasLength(1));
      gateway.failUpdate = false;
      await service.refreshProfile();
      expect(gateway.profiles.last.name, 'Updated nickname');
      expect(gateway.profiles, hasLength(2));
    });

    test('app user info completion automatically fills an open Intercom profile', () async {
      // 使用真实 App 资料写入入口与 Service，注入 SDK/凭据以隔离网络和原生插件。
      final previous = MSXUserInfoCase().getUserInfoCase;
      addTearDown(() => MSXUserInfoCase().setUserInfoCase = previous);
      final gateway = _FakeIntercomGateway();
      late MSXUserInfoManager manager;
      final service = MSXIntercomService(gateway: gateway,
          currentUserId: () => manager.isLogin() ? manager.userId : null,
          currentProfile: () => MSXIntercomProfile.current(manager.getUserInfo()),
          fetchServiceToken: () async => 'mock.payload.signature');
      manager = MSXUserInfoManager(intercom: service);
      manager.updateUserInfo(userInfo: MSXUserInfoModel()
        ..userId = 123
        ..token = 'mock-business-token');
      await service.showCustomerService(isLoggedIn: true,
          userId: '123', language: 'en');
      expect(gateway.profiles.single.name, isNull);
      final synced = Completer<void>();
      gateway.onProfileUpdate = (profile) {
        if (profile.name == 'Loaded nickname') synced.complete();
      };
      manager.updateUserInfo(userInfo: MSXUserInfoModel()
        ..userId = 123
        ..token = 'mock-business-token'
        ..nickName = 'Loaded nickname');
      await synced.future.timeout(const Duration(seconds: 2));
      expect(gateway.profiles.last.name, 'Loaded nickname');
      expect(gateway.events.where((event) => event.startsWith('login:')), ['login:123']);
    });

    test('authenticates a logged-in user and opens the messages space',
        () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async => 'mock.payload.signature',
      );

      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'zh_CN',
      );

      expect(gateway.events, [
        'initialize',
        'logout',
        'jwt',
        'login:user-1',
        'language:zh-CN',
        'messages',
      ]);
    });

    test('opens anonymously when service token retrieval fails', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async => throw Exception('network'),
      );

      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );

      expect(gateway.events, [
        'initialize',
        'logout',
        'login:anonymous',
        'language:en',
        'messages',
      ]);
    });

    test('opens anonymously when service returns an empty token', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async => '',
      );

      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );

      expect(gateway.events, contains('login:anonymous'));
      expect(gateway.events, isNot(contains('login:user-1')));
    });

    test('does not request private token when app user is logged out',
        () async {
      final gateway = _FakeIntercomGateway();
      var tokenRequests = 0;
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async {
          tokenRequests++;
          return 'unexpected-token';
        },
      );

      await service.showCustomerService(isLoggedIn: false, language: 'en');

      expect(tokenRequests, 0);
      expect(gateway.events, contains('login:anonymous'));
    });

    test('uses identified session automatically after token service recovers',
        () async {
      final gateway = _FakeIntercomGateway();
      var tokenRequests = 0;
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async {
          tokenRequests++;
          if (tokenRequests == 1) throw Exception('temporarily unavailable');
          return 'mock.payload.signature';
        },
      );

      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );
      gateway.events.clear();
      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );

      expect(gateway.events, [
        'initialize',
        'jwt',
        'login:user-1',
        'language:en',
        'messages',
      ]);
    });

    test('logs out the previous account before switching identities', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async => 'mock.payload.signature',
      );

      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );
      gateway.events.clear();
      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-2',
        language: 'en',
      );

      expect(gateway.events, [
        'initialize',
        'logout',
        'jwt',
        'login:user-2',
        'language:en',
        'messages',
      ]);
    });

    test('clears Intercom identity when the app user logs out', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: () async => 'mock.payload.signature',
      );
      await service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );
      gateway.events.clear();

      await service.clearSession();

      expect(gateway.events, ['initialize', 'logout']);
    });

    test('deduplicates simultaneous opens', () async {
      final gateway = _FakeIntercomGateway();
      final tokenCompleter = _CompleterTokenProvider();
      final service = MSXIntercomService(
        gateway: gateway,
        fetchServiceToken: tokenCompleter.fetch,
      );

      final first = service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );
      final second = service.showCustomerService(
        isLoggedIn: true,
        userId: 'user-1',
        language: 'en',
      );
      tokenCompleter.complete('mock.payload.signature');
      await Future.wait([first, second]);

      expect(
        gateway.events.where((event) => event == 'messages'),
        hasLength(1),
      );
      expect(tokenCompleter.calls, 1);
    });

    test('token failure preserves identified session and deduplicates language', () async {
      final gateway = _FakeIntercomGateway();
      var calls = 0;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async {
          if (++calls == 1) return 'mock.payload.signature';
          throw StateError('offline');
        });
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      gateway.events.clear();
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.events, ['initialize', 'messages']);
      expect(calls, 2);
    });

    test('anonymous fallback is reused while token remains unavailable', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(gateway: gateway, fetchServiceToken: () async => null);
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      gateway.events.clear();
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.events, ['initialize', 'messages']);
    });

    test('switch to another account cannot reuse previous identified session on failure', () async {
      final gateway = _FakeIntercomGateway();
      var calls = 0;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async => ++calls == 1 ? 'mock.payload.signature' : null);
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      gateway.events.clear();
      await service.showCustomerService(isLoggedIn: true, userId: 'user-2', language: 'en');
      expect(gateway.events, ['initialize', 'logout', 'login:anonymous', 'language:en', 'messages']);
    });

    test('logout invalidates an in-flight token and does not open old conversations', () async {
      final gateway = _FakeIntercomGateway();
      final response = Completer<String?>();
      final started = Completer<void>();
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () { started.complete(); return response.future; });
      final opening = service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      await started.future;
      final clearing = service.clearSession();
      response.complete('mock.payload.signature');
      await Future.wait([opening, clearing]);
      expect(gateway.events, isNot(contains('messages')));
      expect(gateway.events, isNot(contains('jwt')));
      expect(gateway.events.last, 'logout');
    });

    test('account switch during opening queues a fresh operation for new account', () async {
      final gateway = _FakeIntercomGateway();
      final response = Completer<String?>();
      final started = Completer<void>();
      var calls = 0;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () {
          if (++calls == 1) { started.complete(); return response.future; }
          return Future.value('mock.payload.signature');
        });
      final first = service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      await started.future;
      final second = service.showCustomerService(isLoggedIn: true, userId: 'user-2', language: 'en');
      response.complete('mock.payload.signature');
      await Future.wait([first, second]);
      expect(gateway.events, isNot(contains('login:user-1')));
      expect(gateway.events, contains('login:user-2'));
      expect(gateway.events.where((e) => e == 'messages'), hasLength(1));
    });

    test('live user check rejects old identity even without a second open', () async {
      String? owner = 'user-1';
      final started = Completer<void>();
      final response = Completer<String?>();
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(gateway: gateway, currentUserId: () => owner,
        fetchServiceToken: () { started.complete(); return response.future; });
      final opening = service.showCustomerService(isLoggedIn: true, userId: owner, language: 'en');
      await started.future;
      owner = 'user-2';
      response.complete('mock.payload.signature');
      await opening;
      expect(gateway.events, isNot(contains('messages')));
      expect(gateway.events, isNot(contains('login:user-1')));
    });

    test('SDK authentication failure cleans credentials and permits anonymous retry', () async {
      final gateway = _FakeIntercomGateway()..failLogin = true;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async => 'mock.payload.signature');
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.events, contains('login:anonymous'));
      gateway.failLogin = false;
      gateway.events.clear();
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.events, contains('login:user-1'));
    });

    test('anonymous SDK failure propagates and subsequent open can retry', () async {
      final gateway = _FakeIntercomGateway()..failAnonymous = true;
      final service = MSXIntercomService(gateway: gateway, fetchServiceToken: () async => null);
      await expectLater(service.showCustomerService(isLoggedIn: false, language: 'en'),
        throwsA(isA<MSXIntercomSdkException>()));
      expect(gateway.events, isNot(contains('messages')));
      gateway.failAnonymous = false;
      await service.showCustomerService(isLoggedIn: false, language: 'en');
      expect(gateway.events.last, 'messages');
    });

    test('legacy HMAC uses hash credential API', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(gateway: gateway, fetchServiceToken: () async => 'mock-hmac');
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.events, contains('hash'));
      expect(gateway.events, isNot(contains('jwt')));
    });

    test('profile updates only when changed; logged-in fallback sends default name and email', () async {
      final gateway = _FakeIntercomGateway();
      var token = 'mock.payload.signature';
      final service = MSXIntercomService(gateway: gateway, fetchServiceToken: () async => token);
      final profile = MSXIntercomProfile(name: ' Test ', email: ' demo@example.test ', attributes: {
        'app_platform': 'ios', 'device_model': 'iPhone15,3',
        'os_version': 'test-os', 'app_build_number': '123',
      });
      for (var i = 0; i < 2; i++) {
        await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en', profile: profile);
      }
      expect(gateway.profiles, hasLength(1));
      expect(gateway.profiles.single.name, 'Test');
      final changed = MSXIntercomProfile(name: 'Next', email: '', attributes: {'app_platform': 'ios'});
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en', profile: changed);
      expect(gateway.profiles, hasLength(2));
      expect(gateway.profiles.last.email, isNull);
      token = '';
      await service.showCustomerService(isLoggedIn: true, userId: 'user-2', language: 'en', profile: profile);
      expect(gateway.profiles.last.name, 'Test');
      expect(gateway.profiles.last.email, 'demo@example.test');
      expect(gateway.profiles.last.attributes, isEmpty);
    });

    test('profile and language failure do not prevent opening and retry next time', () async {
      final gateway = _FakeIntercomGateway()..failUpdate = true;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async => 'mock.payload.signature');
      final profile = MSXIntercomProfile(name: 'Test');
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en', profile: profile);
      expect(gateway.events.last, 'messages');
      gateway.failUpdate = false;
      gateway.events.clear();
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en', profile: profile);
      expect(gateway.events, contains('language:en'));
      expect(gateway.events, contains('profile'));
      expect(gateway.profiles, hasLength(1));
    });

    test('same user refreshes credentials without relogin or redundant updates', () async {
      final gateway = _FakeIntercomGateway();
      var calls = 0;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async { calls++; return 'mock.payload.signature'; });
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      gateway.events.clear();
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.events, ['initialize', 'jwt', 'messages']);
      expect(calls, 2);
    });

    test('profile allows only nonempty scalar environment attributes', () {
      final profile = MSXIntercomProfile(name: ' ', email: '', attributes: {
        'app_platform': ' ios ', 'app_version': '',
        'app_environment': ['invalid'], 'business_user': 'mock-user',
      });
      expect(profile.name, isNull);
      expect(profile.email, isNull);
      expect(profile.anonymous().attributes, {'app_platform': 'ios'});
    });

    test('old unread events are suppressed on account change and logout', () async {
      String? owner = 'user-1';
      final gateway = _FakeIntercomGateway();
      addTearDown(gateway.unreadEvents.close);
      final service = MSXIntercomService(gateway: gateway, currentUserId: () => owner,
        fetchServiceToken: () async => 'mock.payload.signature');
      final counts = <dynamic>[];
      final subscription = service.unreadCountStream.listen(counts.add);
      addTearDown(subscription.cancel);
      await service.showCustomerService(isLoggedIn: true, userId: owner, language: 'en');
      gateway.unreadEvents.add(3);
      await Future<void>.delayed(Duration.zero);
      owner = 'user-2';
      gateway.unreadEvents.add(9);
      await Future<void>.delayed(Duration.zero);
      await service.clearSession();
      gateway.unreadEvents.add(12);
      await Future<void>.delayed(Duration.zero);
      expect(counts, [3, 0, 0]);
    });

    test('logged-out session does not upload available stale identity', () async {
      final gateway = _FakeIntercomGateway();
      var calls = 0;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async { calls++; return null; });
      await service.showCustomerService(isLoggedIn: false, userId: 'user-1', language: 'en',
        profile: MSXIntercomProfile(userId: 'user-1', accountId: 'account-1', name: 'Test', email: 'test@example.test', attributes: {'device_model': 'test-model'}));
      expect(calls, 0);
      expect(gateway.profiles.single.attributes, isEmpty);
      expect(gateway.profiles.single.name, isNull);
      expect(gateway.profiles.single.email, isNull);
    });

    test('fallback uses default fields and recovery keeps existing login id', () async {
      final gateway = _FakeIntercomGateway();
      String? token;
      final service = MSXIntercomService(gateway: gateway, fetchServiceToken: () async => token);
      final profile = MSXIntercomProfile(userId: 'user-1', accountId: 'account-1', name: 'Test', email: 'test@example.test');
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en', profile: profile);
      expect(gateway.profiles.single.attributes, isEmpty);
      expect(gateway.profiles.single.name, 'Test');
      expect(gateway.profiles.single.email, 'test@example.test');
      expect(gateway.events, isNot(contains('login:user-1')));
      token = 'mock.payload.signature';
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en', profile: profile);
      expect(gateway.profiles.last.attributes, isEmpty);
      expect(gateway.profiles.last.email, 'test@example.test');
      expect(gateway.events, contains('login:user-1'));
      await service.clearSession();
      await service.showCustomerService(isLoggedIn: false, language: 'en', profile: profile);
      expect(gateway.profiles.last.attributes, isEmpty);
      expect(gateway.profiles.last.email, isNull);
    });

    test('profile from another account cannot be attributed to current owner', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(gateway: gateway, fetchServiceToken: () async => null);
      await service.showCustomerService(isLoggedIn: true, userId: 'user-2', language: 'en',
        profile: MSXIntercomProfile(userId: 'user-1', accountId: 'account-1', name: 'Old', attributes: {'device_model': 'test-model'}));
      expect(gateway.profiles.single.attributes, isEmpty);
      expect(gateway.profiles.single.name, isNull);
    });

    test('account reference is never mapped to a default user or company field', () {
      final withAccount = MSXIntercomProfile(userId: 'user-1', accountId: 'account-1')
        .forSession(owner: 'user-1', identified: false);
      final withoutAccount = MSXIntercomProfile(userId: 'user-1')
        .forSession(owner: 'user-1', identified: false);
      expect(withAccount.attributes, isEmpty);
      expect(withoutAccount.attributes, isEmpty);
      expect(withoutAccount.sameAs(withAccount), isTrue);
    });

    test('Bearer-wrapped token is normalized before native SDK registration', () async {
      final gateway = _FakeIntercomGateway();
      final service = MSXIntercomService(gateway: gateway,
          fetchServiceToken: () async => ' Bearer mock.payload.signature ');
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      expect(gateway.lastJwt == 'mock.payload.signature', isTrue);
      expect(gateway.events, contains('login:user-1'));
    });

    test('maps app languages to Intercom locales', () {
      expect(MSXIntercomService.intercomLanguage('zh_CN'), 'zh-CN');
      expect(MSXIntercomService.intercomLanguage('zh_TW'), 'zh-TW');
      expect(MSXIntercomService.intercomLanguage('ja'), 'ja');
      expect(MSXIntercomService.intercomLanguage('unknown'), 'en');
    });

    test('formats unread conversation counts with a 99 plus cap', () {
      expect(MSXIntercomService.formatUnreadCount(1), '1');
      expect(MSXIntercomService.formatUnreadCount(99), '99');
      expect(MSXIntercomService.formatUnreadCount(100), '99+');
    });

    test('unread refresh does not authenticate or create a session', () async {
      final gateway = _FakeIntercomGateway()..unreadCount = 12;
      var calls = 0;
      final service = MSXIntercomService(gateway: gateway,
        fetchServiceToken: () async { calls++; return 'mock.payload.signature'; });
      expect(await service.refreshUnreadCount(isLoggedIn: true, userId: 'user-1', language: 'en'), 0);
      expect(calls, 0);
      expect(gateway.events, ['initialize', 'logout']);
      await service.showCustomerService(isLoggedIn: true, userId: 'user-1', language: 'en');
      gateway.events.clear();
      expect(await service.refreshUnreadCount(isLoggedIn: true, userId: 'user-1', language: 'en'), 12);
      expect(calls, 1);
      expect(gateway.events, ['initialize', 'unread-count']);
    });

  });
}

class _FakeIntercomGateway implements MSXIntercomGateway {
  final List<String> events = [];
  int unreadCount = 0;
  String? lastJwt;
  bool failLogin = false;
  bool failAnonymous = false;
  bool failUpdate = false;
  final profiles = <MSXIntercomProfile>[];
  void Function(MSXIntercomProfile)? onProfileUpdate;
  final StreamController<dynamic> unreadEvents = StreamController<dynamic>();

  @override
  Future<void> initialize() async => events.add('initialize');

  @override
  Future<void> setUserJwt(String jwt) async {
    lastJwt = jwt;
    events.add('jwt');
  }

  @override
  Future<void> loginIdentifiedUser(String userId) async {
    events.add('login:$userId');
    if (failLogin) throw MSXIntercomSdkException(400);
  }

  @override
  Future<void> loginUnidentifiedUser() async {
    events.add('login:anonymous');
    if (failAnonymous) throw MSXIntercomSdkException(400);
  }

  @override
  Future<void> setUserHash(String hash) async => events.add('hash');

  @override
  Future<void> updateProfile(MSXIntercomProfile profile) async {
    events.add('profile');
    if (failUpdate) throw MSXIntercomSdkException(400);
    profiles.add(profile);
    onProfileUpdate?.call(profile);
  }

  @override
  Future<void> updateLanguage(String language) async {
    events.add('language:$language');
    if (failUpdate) throw MSXIntercomSdkException(400);
  }

  @override
  Future<void> displayMessages() async => events.add('messages');

  @override
  Future<int> unreadConversationCount() async {
    events.add('unread-count');
    return unreadCount;
  }

  @override
  Stream<dynamic> getUnreadStream() => unreadEvents.stream;

  @override
  Future<void> logout() async => events.add('logout');
}

class _CompleterTokenProvider {
  final Completer<String?> _completer = Completer<String?>();
  int calls = 0;

  Future<String?> fetch() {
    calls++;
    return _completer.future;
  }

  void complete(String value) => _completer.complete(value);
}
