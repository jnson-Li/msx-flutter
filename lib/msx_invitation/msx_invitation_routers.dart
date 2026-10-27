import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_page.dart';

/// 邀请返佣模块路由
class MSXInvitationRouters {
  /// 成为合伙人申请页面
  static const partnerApplyPage = "/invitation/partner_apply";

  /// 跳转成为合伙人申请页面，返回 true 表示申请已提交成功
  static Future<bool?> startPartnerApplyPage(BuildContext context) {
    return context.push<bool>(partnerApplyPage);
  }

  static final routersList = [
    GoRoute(
        path: partnerApplyPage,
        builder: (context, state) {
          return const MSXPartnerApplyPage();
        }),
  ];
}
