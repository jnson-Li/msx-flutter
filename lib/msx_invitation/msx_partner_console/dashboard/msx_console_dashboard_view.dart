import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_invite_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_summary_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_trend_section.dart';

/// 数据看板页面。
class MSXConsoleDashboardView extends StatelessWidget {
  const MSXConsoleDashboardView({
    super.key,
    required this.onMoreRegistrations,
    this.create,
  });

  /// 「最近30天注册 · 更多」：跳转到我的表现 · 直属直客
  final VoidCallback onMoreRegistrations;

  /// 自定义 Controller 构造，单测注入数据源和时间
  final MSXConsoleDashboardController Function()? create;

  @override
  Widget build(BuildContext context) {
    return MSXConsoleControllerScope<MSXConsoleDashboardController>(
      create: create ?? MSXConsoleDashboardController.new,
      builder: (context, controller) => _DashboardBody(
        controller: controller,
        onMoreRegistrations: onMoreRegistrations,
      ),
    );
  }
}

/// 看板主体：顶部周期栏常驻；汇总区按加载状态展示加载中 / 失败 / 内容，下拉可刷新。
class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.controller,
    required this.onMoreRegistrations,
  });

  final MSXConsoleDashboardController controller;
  final VoidCallback onMoreRegistrations;

  Future<void> _onPeriodSelected(
    BuildContext context,
    MSXDashboardPeriod period,
  ) async {
    if (period != MSXDashboardPeriod.custom) {
      await controller.selectPeriod(period);
      return;
    }
    final range = await showMSXConsoleDateRangeSheet(
      context,
      initial: controller.range.value,
    );
    if (range != null) {
      await controller.selectPeriod(period, customRange: range);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MSXConsoleRefresh(
      onRefresh: controller.loadSummary,
      child: ListView(
        padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing40),
        children: [
          Obx(
            () => MSXDashboardPeriodBar(
              period: controller.period.value,
              range: controller.range.value,
              onSelected: (period) => _onPeriodSelected(context, period),
            ),
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          Obx(() {
            final summary = controller.summary.value;
            final status = controller.status.value;
            if (status != MSXConsoleLoadStatus.content || summary == null) {
              return MSXConsoleStateView(
                status: status,
                onRetry: controller.loadSummary,
              );
            }
            return Column(
              children: [
                MSXDashboardRebateCard(
                  rebate: summary.rebate,
                  onRefresh: controller.loadSummary,
                ),
                const SizedBox(height: MSXUIConstants.spacing12),
                MSXDashboardOverviewCard(overview: summary.overview),
                const SizedBox(height: MSXUIConstants.spacing12),
                MSXDashboardInviteCard(invite: summary.invite),
                const SizedBox(height: MSXUIConstants.spacing12),
                MSXDashboardRegistrationCard(
                  registrations: summary.registrations,
                  onMore: onMoreRegistrations,
                ),
                const SizedBox(height: MSXUIConstants.spacing24),
              ],
            );
          }),
          MSXDashboardTrendSection(controller: controller),
        ],
      ),
    );
  }
}
