import 'package:flutter/material.dart';
import 'package:msx/msx_invitation/msx_invitation_routers.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_payout_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_direct_client_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_partner_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_promotion_performance_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_invite_code_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_order_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_views.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_register_page_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_short_link_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_shell_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/risk_rule/msx_console_risk_rule_view.dart';

/// 根据二级页创建对应的内容页面。
///
/// [shell] 用于页面之间的跳转，例如看板「更多」跳到我的表现 · 直属直客。
Widget buildConsoleTabContent(
  MSXConsoleTab tab,
  MSXPartnerConsoleShellController shell,
) {
  switch (tab) {
    case MSXConsoleTab.dashboard:
      return MSXConsoleDashboardView(
        onMoreRegistrations: () => shell.selectTab(MSXConsoleTab.directClient),
      );
    case MSXConsoleTab.inviteCode:
      return MSXConsoleInviteCodeView(
        onPerformance: () =>
            shell.selectTab(MSXConsoleTab.performanceInviteCode),
      );
    case MSXConsoleTab.shortLink:
      return MSXConsoleShortLinkView(
        onPerformance: () =>
            shell.selectTab(MSXConsoleTab.performanceShortLink),
      );
    case MSXConsoleTab.registerPage:
      return MSXConsoleRegisterPageView(
        onPreview: (context, profile, inviteCode) =>
            MSXInvitationRouters.startRegisterPreviewPage(
          context,
          profile: profile,
          inviteCode: inviteCode,
        ),
      );
    case MSXConsoleTab.contractCommission:
      return const MSXConsoleCommissionView(
        market: MSXCommissionMarket.contract,
      );
    case MSXConsoleTab.spotCommission:
      return const MSXConsoleCommissionView(market: MSXCommissionMarket.spot);
    case MSXConsoleTab.payoutRecord:
      return const MSXConsolePayoutView();
    case MSXConsoleTab.directClient:
      return MSXConsoleDirectClientView(
        onViewOrders: (uid) =>
            shell.openWithKeyword(MSXConsoleTab.contractOrder, uid),
      );
    case MSXConsoleTab.partner:
      return MSXConsolePartnerView(
        onViewOrders: (uid) =>
            shell.openWithKeyword(MSXConsoleTab.contractOrder, uid),
      );
    case MSXConsoleTab.performanceInviteCode:
      return const MSXConsolePromotionPerformanceView(
        kind: MSXPromotionPerformanceKind.inviteCode,
      );
    case MSXConsoleTab.performanceShortLink:
      return const MSXConsolePromotionPerformanceView(
        kind: MSXPromotionPerformanceKind.shortLink,
      );
    case MSXConsoleTab.position:
      return const MSXConsolePositionView();
    case MSXConsoleTab.depositWithdraw:
      return const MSXConsoleTransferView();
    case MSXConsoleTab.asset:
      return const MSXConsoleAssetView();
    case MSXConsoleTab.contractOrder:
      return MSXConsoleOrderView(
        market: MSXOrderMarket.contract,
        keywordSource: shell.keywordSourceOf(tab),
      );
    case MSXConsoleTab.spotOrder:
      return MSXConsoleOrderView(
        market: MSXOrderMarket.spot,
        keywordSource: shell.keywordSourceOf(tab),
      );
    case MSXConsoleTab.riskRule:
      return const MSXConsoleRiskRuleView();
  }
}
