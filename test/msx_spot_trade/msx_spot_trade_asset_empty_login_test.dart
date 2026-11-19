import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_spot_trade/msx_spot_trade_asset.dart';

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  test('未登录点击空资产入口只跳登录，不执行充值或划转', () {
    MSXUserInfoCase().setUserInfoCase = null;
    var authorized = 0;
    var needLogin = 0;

    msxHandleEmptySpotAssetsTap(
      onAuthorized: () => authorized++,
      onNeedLogin: () => needLogin++,
    );

    expect(needLogin, 1);
    expect(authorized, 0);
  });

  test('已登录点击空资产入口执行充值或划转，不跳登录', () {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-empty-assets');
    var authorized = 0;
    var needLogin = 0;

    msxHandleEmptySpotAssetsTap(
      onAuthorized: () => authorized++,
      onNeedLogin: () => needLogin++,
    );

    expect(authorized, 1);
    expect(needLogin, 0);
  });

  test('注入未登录态时同样只触发登录回调', () {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-should-ignore');
    var authorized = 0;
    var needLogin = 0;

    msxHandleEmptySpotAssetsTap(
      isLogin: () => false,
      onAuthorized: () => authorized++,
      onNeedLogin: () => needLogin++,
    );

    expect(needLogin, 1);
    expect(authorized, 0);
  });
}
