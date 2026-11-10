import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  final session = MSXUserInfoCase();

  MSXUserInfoModel profile({
    int? userId = 1,
    int? accountId = 10,
    String? token = 'fixture-a',
  }) =>
      MSXUserInfoModel(userId: userId, accountId: accountId, token: token);

  tearDown(() => session.setUserInfoCase = null);

  void checkTransition(
    String label,
    MSXUserInfoModel? before,
    MSXUserInfoModel? after,
    int delta,
  ) {
    test('更新资料时会话代数正确变化：$label', () {
      session.setUserInfoCase = before;
      final generation = session.sessionGeneration;
      session.setUserInfoCase = after;
      expect(session.sessionGeneration, generation + delta);
    });
  }

  checkTransition('未登录保持未登录', null, null, 0);
  checkTransition('登录', profile(token: null), profile(), 1);
  checkTransition('退出并清空资料', profile(), null, 1);
  checkTransition('同账号清空令牌', profile(), profile(token: null), 1);
  checkTransition('切换用户', profile(), profile(userId: 2), 1);
  checkTransition('切换子账号', profile(), profile(accountId: 11), 1);
  checkTransition('同账号换令牌', profile(), profile(token: 'fixture-b'), 0);
  checkTransition(
    '两个 ID 缺失时换令牌',
    profile(userId: null, accountId: null),
    profile(userId: null, accountId: null, token: 'fixture-b'),
    1,
  );

  test('无身份标识时单独换令牌会使会话失效', () {
    session.setUserInfoCase = profile(userId: null, accountId: null);
    final generation = session.sessionGeneration;
    session.setUserAccessToken = 'fixture-b';
    expect(session.sessionGeneration, generation + 1);
  });

  test('单独写入令牌时，登录和退出分别使会话失效', () {
    session.setUserInfoCase = profile(token: null);
    final generation = session.sessionGeneration;
    session.setUserAccessToken = 'fixture-a';
    expect(session.sessionGeneration, generation + 1);
    session.setUserAccessToken = null;
    expect(session.sessionGeneration, generation + 2);
  });
}
