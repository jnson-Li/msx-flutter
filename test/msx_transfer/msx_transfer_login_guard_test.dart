import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_transfer/msx_transfer_login_guard.dart';

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  test('未登录进入划转只触发登录回调，不放行', () {
    MSXUserInfoCase().setUserInfoCase = null;
    var needLogin = 0;

    final allowed = msxEnsureTransferLogin(
      onNeedLogin: () => needLogin++,
    );

    expect(allowed, isFalse);
    expect(needLogin, 1);
  });

  test('已登录进入划转放行，不触发登录回调', () {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-transfer-login');
    var needLogin = 0;

    final allowed = msxEnsureTransferLogin(
      onNeedLogin: () => needLogin++,
    );

    expect(allowed, isTrue);
    expect(needLogin, 0);
  });

  test('注入未登录态时同样只触发登录回调', () {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-should-ignore');
    var needLogin = 0;

    final allowed = msxEnsureTransferLogin(
      isLogin: () => false,
      onNeedLogin: () => needLogin++,
    );

    expect(allowed, isFalse);
    expect(needLogin, 1);
  });
}
