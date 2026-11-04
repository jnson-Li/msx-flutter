import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_vajra_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 模拟登录：注入带 token 的用户信息（测试用占位值，非真实凭据）
void _login() {
  MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
    ..userId = 9527
    ..token = 'test-token';
}

/// 模拟退出登录：清空用户信息
void _logout() {
  MSXUserInfoCase().setUserInfoCase = null;
}

void main() {
  late MSXVajraCardController controller;
  final needLoginItem = MSXHomeVajraViewItem(
      isNeedLogin: 1, link: 'msx://withdraw', name: 'Withdraw');
  final publicItem =
      MSXHomeVajraViewItem(isNeedLogin: 0, link: 'msx://saving', name: 'Earn');
  final moreItem =
      MSXHomeVajraViewItem(isNeedLogin: 0, link: 'vajra/more', name: 'More');

  setUp(() {
    controller = MSXVajraCardController();
    _logout();
  });

  tearDown(_logout);

  group('MSXVajraCardController.resolveTapAction', () {
    test('“更多”按钮无论是否登录都进入编辑页', () {
      expect(controller.resolveTapAction(moreItem), MSXVajraTapAction.openEdit);
      _login();
      expect(controller.resolveTapAction(moreItem), MSXVajraTapAction.openEdit);
    });

    test('无需登录的入口未登录和登录时都直接跳转链接', () {
      expect(
          controller.resolveTapAction(publicItem), MSXVajraTapAction.openLink);
      _login();
      expect(
          controller.resolveTapAction(publicItem), MSXVajraTapAction.openLink);
    });

    test('需要登录的入口：未登录跳转登录，登录后跳转链接', () {
      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.requireLogin);
      _login();
      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.openLink);
    });

    test('回归：未登录点击后再登录，同一控制器不再拦截去登录', () {
      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.requireLogin);

      _login();

      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.openLink);
    });

    test('回归：登录后点击再退出登录，同一控制器重新拦截去登录', () {
      _login();
      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.openLink);

      _logout();

      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.requireLogin);
    });

    test('token 为空字符串视为未登录', () {
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()..token = '';

      expect(controller.resolveTapAction(needLoginItem),
          MSXVajraTapAction.requireLogin);
    });
  });
}
