import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

class _Manager extends MSXUserInfoManager {
  _Manager(Future<Map<String, dynamic>> Function(String) fetch)
      : super(fetchProfile: fetch);

  MSXUserInfoModel? cached;
  MSXUserInfoModel? synced;

  @override
  MSXUserInfoModel? getCachedUserInfo() => cached;

  @override
  void saveUserInfoCache({required MSXUserInfoModel userInfo}) =>
      cached = userInfo;

  @override
  void syncProfileIntegrations(MSXUserInfoModel profile) => synced = profile;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final userCase = MSXUserInfoCase();

  tearDown(() {
    userCase.setUserInfoCase = null;
    MSXRequest().userInfo = null;
  });

  test('无登录或缓存时不请求用户资料', () async {
    final manager =
        _Manager((_) async => throw StateError('unexpected request'));
    expect(await manager.getUserInfoFromApi(), isNull);
    expect(manager.cached, isNull);
  });

  test('登录成功和后续刷新会写入资料、请求身份与缓存', () async {
    var calls = 0;
    final manager = _Manager((token) async {
      expect(token, 'fixture-a');
      return {'userId': 1, 'nickName': 'profile-${++calls}'};
    });

    final signedIn = await manager.getUserInfoFromApi(token: 'fixture-a');
    expect(signedIn?.nickName, 'profile-1');
    expect(signedIn?.token, 'fixture-a');

    final refreshed = await manager.getUserInfoFromApi();
    expect(refreshed?.nickName, 'profile-2');
    expect(manager.getUserInfo(), same(refreshed));
    expect(MSXRequest().userInfo, same(refreshed));
    expect(manager.cached, same(refreshed));
    expect(manager.synced, same(refreshed));
  });

  test('同账号更换令牌保留会话，退出后使会话失效', () {
    userCase.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'fixture-a');
    final generation = userCase.sessionGeneration;
    userCase.setUserAccessToken = 'fixture-b';
    userCase.setUserInfoCase = MSXUserInfoModel(userId: 1, token: 'fixture-c');
    expect(userCase.sessionGeneration, generation);
    userCase.setUserAccessToken = null;
    expect(userCase.sessionGeneration, greaterThan(generation));
  });

  test('同账号换令牌后，在途旧令牌资料不会覆盖当前状态', () async {
    final current =
        MSXUserInfoModel(userId: 1, accountId: 10, token: 'fixture-a');
    userCase.setUserInfoCase = current;
    MSXRequest().userInfo = current;
    final generation = userCase.sessionGeneration;
    final response = Completer<Map<String, dynamic>>();
    final manager = _Manager((token) {
      expect(token, 'fixture-a');
      return response.future;
    });

    final pending = manager.getUserInfoFromApi();
    userCase.setUserAccessToken = 'fixture-b';
    expect(userCase.sessionGeneration, generation);
    response.complete({'userId': 1, 'accountId': 10, 'nickName': 'old'});

    expect(await pending, isNull);
    expect(manager.getUserInfo(), same(current));
    expect(manager.getUserInfo()?.token, 'fixture-b');
    expect(MSXRequest().userInfo, same(current));
    expect(manager.cached, isNull);
    expect(manager.synced, isNull);
  });

  for (final nextId in [1, 2]) {
    test('旧资料请求不会写回已重新登录的账号 (id=$nextId)', () async {
      userCase.setUserInfoCase =
          MSXUserInfoModel(userId: 1, token: 'fixture-a');
      final response = Completer<Map<String, dynamic>>();
      final manager = _Manager((token) {
        expect(token, 'fixture-a');
        return response.future;
      });

      final pending = manager.getUserInfoFromApi();
      userCase.setUserInfoCase = null;
      final current = MSXUserInfoModel(
        userId: nextId,
        token: nextId == 1 ? 'fixture-a' : 'fixture-b',
      );
      userCase.setUserInfoCase = current;
      MSXRequest().userInfo = current;
      response.complete({'userId': 1, 'nickName': 'old profile'});

      expect(await pending, isNull);
      expect(manager.getUserInfo(), same(current));
      expect(manager.cached, isNull);
      expect(manager.synced, isNull);
      expect(MSXRequest().userInfo, same(current));
    });
  }

  test('跨 manager 实例时，稍早发起的请求不能写回旧资料', () async {
    final current = MSXUserInfoModel(userId: 1, token: 'fixture-a');
    userCase.setUserInfoCase = current;
    MSXRequest().userInfo = current;
    final first = Completer<Map<String, dynamic>>();
    final second = Completer<Map<String, dynamic>>();
    final old = MSXUserInfoManager(fetchProfile: (_) => first.future)
        .getUserInfoFromApi();
    final newer = MSXUserInfoManager(fetchProfile: (_) => second.future)
        .getUserInfoFromApi();

    first.complete({'userId': 1, 'nickName': 'old profile'});
    expect(await old, isNull);
    expect(userCase.getUserInfoCase, same(current));
    expect(MSXRequest().userInfo, same(current));

    userCase.setUserInfoCase = null;
    second.complete({'userId': 1});
    expect(await newer, isNull);
  });
}
