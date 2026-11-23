import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_page.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_page.dart';

/// 邀请返佣模块路由
class MSXInvitationRouters {
  /// 成为合伙人申请页面
  static const partnerApplyPage = "/invitation/partner_apply";

  /// 合伙人管理后台，支持 module / tab 查询参数直接打开某个二级页
  static const partnerConsolePage = "/invitation/partner_console";

  /// 跳转成为合伙人申请页面，返回 true 表示申请已提交成功
  static Future<bool?> startPartnerApplyPage(BuildContext context) {
    return context.push<bool>(partnerApplyPage);
  }

  /// 跳转合伙人管理后台；不传 [tab] 时打开数据看板
  static Future<void> startPartnerConsolePage(
    BuildContext context, {
    MSXConsoleTab? tab,
  }) {
    final uri = Uri(
      path: partnerConsolePage,
      queryParameters: tab == null
          ? null
          : {'module': tab.module.id, 'tab': tab.id},
    );
    return context.push<void>(uri.toString());
  }

  static final routersList = [
    GoRoute(
        path: partnerApplyPage,
        builder: (context, state) {
          return const MSXPartnerApplyPage();
        }),
    GoRoute(
        path: partnerConsolePage,
        builder: (context, state) {
          final params = state.queryParams;
          return MSXPartnerConsolePage(
            initialTab: MSXConsoleTab.resolve(
              module: params['module'],
              tab: params['tab'],
            ),
          );
        }),
  ];
}
