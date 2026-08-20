import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_user_center/msx_user_center_navigator_page.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_user_center/msx_ui/msx_edit_account_info_page.dart';
import 'package:msx/msx_user_center/msx_ui/msx_user_center_main_page.dart';
import 'package:go_router/go_router.dart';

///
class MSXUserCenterRouters {

  /// 用户中心导航页
  static const userCenterPath = '/personal-center';

  /// 账号信息页面(tab: 个人资料、安全中心、消息中心)
  static const accountInfo = "/account_info";

  /// 修改个人资料
  static const editAccountInfo = '/edit_account_info';


  static void toAccountInfoPage(BuildContext context,
      {bool? showLoginOutBtn, int pageIndex = 0}) {
    context.push('${MSXUserCenterRouters.accountInfo}?showLoginOutBtn=$showLoginOutBtn&pageIndex=$pageIndex');
  }

  static void editAccountInfoPage(BuildContext context) {
    context.push(MSXUserCenterRouters.editAccountInfo);
  }

  static final routersList = [
    GoRoute(
      path: userCenterPath,
      builder: (context, state) {
        return const MSXUserCenterNavigatorPage();
      },
    ),
    GoRoute(
        path: accountInfo,
        builder: (context, state) {
          bool showLoginOutBtn =
              state.queryParams['showLoginOutBtn']?.toBool() ?? true;
          int pageIndex = state.queryParams['pageIndex']?.toInt() ?? 0;
          return MSXUserCenterMainPage(
              showLoginOutBtn: showLoginOutBtn, pageIndex: pageIndex);
        }),
    GoRoute(
        path: editAccountInfo,
        builder: (context, state) {
          return const MSXEditAccountInfoPage();
        }),
  ];
}
