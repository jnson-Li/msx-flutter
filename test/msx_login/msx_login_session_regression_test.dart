import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

void main() {
  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
    MSXLoginFaModel().clear();
  });

  // 页面改造前锁定登录状态边界；仅使用内存数据，不访问原生存储和网络。
  test('未登录、登录、用户资料刷新和退出后的内存登录态', () {
    final manager = MSXUserInfoManager();
    manager.updateUserInfo(userInfo: null);
    expect(manager.isLogin(), isFalse);
    manager.updateUserInfo(userInfo: MSXUserInfoModel(token: 'fixture'));
    expect(manager.isLogin(), isTrue);
    manager.updateUserInfo(
        userInfo: MSXUserInfoModel(token: 'fixture-refreshed'));
    expect(manager.isLogin(), isTrue);
    manager.updateUserInfo(userInfo: null);
    expect(manager.isLogin(), isFalse);
    expect(manager.getUserInfo(), isNull);
  });

  test('2FA 登录上下文不会因进入邮箱验证就建立登录态，并可清理', () {
    MSXUserInfoCase().setUserInfoCase = null;
    final fa = MSXLoginFaModel();
    fa.setLoginFaModel(
        mLoginType: MSXLoginType.email, mLoginUser: 'fixture@example.com');
    expect(fa.isMobile(), isFalse);
    expect(fa.isSubAccountLogin(), isFalse);
    expect(MSXUserInfoManager().isLogin(), isFalse);
    fa.clear();
    expect(fa.loginUser, isNull);
    expect(fa.loginType, isNull);
    expect(fa.country, isNull);
  });
}
