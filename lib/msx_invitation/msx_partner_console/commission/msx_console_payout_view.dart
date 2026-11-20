import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_more_listener.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 佣金明细 · 发放记录：时间和类型两个下拉 + 重置 / 搜索，下方为发放记录表格。
class MSXConsolePayoutView extends StatelessWidget {
  const MSXConsolePayoutView({super.key, this.create});

  final MSXConsolePayoutController Function()? create;

  static const timeKey = Key('partner_console_payout_time');
  static const typeKey = Key('partner_console_payout_type');
  static const resetKey = Key('partner_console_payout_reset');
  static const searchKey = Key('partner_console_payout_search');
  static const allTypeId = 'all';

  @override
  Widget build(BuildContext context) {
    return MSXConsoleControllerScope<MSXConsolePayoutController>(
      create: create ?? MSXConsolePayoutController.new,
      builder: (context, controller) => MSXConsoleLoadMoreListener(
        onLoadMore: controller.loadMoreOnScroll,
        child: MSXConsoleRefresh(
        onRefresh: controller.refreshList,
        child: ListView(
            padding: const EdgeInsets.all(MSXUIConstants.spacing16),
            children: [
              _PayoutFilterCard(controller: controller),
              const SizedBox(height: MSXUIConstants.spacing16),
              MSXConsoleListTable<MSXPayoutRecord>(
                controller: controller,
                columns: _columns(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<MSXConsoleTableColumn<MSXPayoutRecord>> _columns(BuildContext context) {
    final l10n = context.l10n();
    return [
      MSXConsoleTableColumn(title: 'UID', width: 132, text: (row) => row.uid),
      MSXConsoleTableColumn(
        title: l10n.partner_console_date,
        width: 184,
        text: (row) => MSXConsoleCommissionView.timeFormat.format(row.time),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_type,
        width: 112,
        text: (row) => row.type.label(l10n),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_rebate_coin,
        width: 112,
        text: (row) => row.coin,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_rebate_amount,
        width: 112,
        text: (row) => MSXConsoleFormat.truncated(row.amount, 8),
      ),
    ];
  }
}

/// 发放记录筛选卡片：下拉修改的是草稿，点「搜索」才查询，「重置」恢复默认并查询。
class _PayoutFilterCard extends StatelessWidget {
  const _PayoutFilterCard({required this.controller});

  final MSXConsolePayoutController controller;

  Future<void> _pickTime(BuildContext context) async {
    final range = await pickMSXConsoleDateRange(
      context,
      current: controller.draft.value.range,
    );
    if (range != null) {
      controller.draft.value = controller.draft.value.copyWith(range: range);
    }
  }

  Future<void> _pickType(BuildContext context) async {
    final l10n = context.l10n();
    final current = controller.draft.value.type;
    final id = await showMSXConsoleSelectSheet(
      context,
      title: l10n.partner_console_type,
      selectedId: current?.name ?? MSXConsolePayoutView.allTypeId,
      defaultId: MSXConsolePayoutView.allTypeId,
      options: [
        MSXConsoleOption(id: MSXConsolePayoutView.allTypeId, label: l10n.all),
        for (final type in MSXRebateType.values)
          MSXConsoleOption(id: type.name, label: type.label(l10n)),
      ],
    );
    if (id == null) {
      return;
    }
    final type = id == MSXConsolePayoutView.allTypeId
        ? null
        : MSXRebateType.values.byName(id);
    controller.draft.value = controller.draft.value.copyWith(type: () => type);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return MSXConsoleSectionCard(
      margin: EdgeInsets.zero,
      child: Obx(() {
        final draft = controller.draft.value;
        return Column(
          children: [
            _DropdownRow(
              key: MSXConsolePayoutView.timeKey,
              label: l10n.partner_console_time,
              value: draft.range.label(l10n),
              onTap: () => _pickTime(context),
            ),
            const SizedBox(height: MSXUIConstants.spacing12),
            _DropdownRow(
              key: MSXConsolePayoutView.typeKey,
              label: l10n.partner_console_type,
              value: draft.type?.label(l10n) ?? l10n.all,
              onTap: () => _pickType(context),
            ),
            const SizedBox(height: MSXUIConstants.spacing12),
            Row(
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: MSXConsolePayoutView.resetKey,
                    child: MSXGeneralButton(
                      label: l10n.reset,
                      style: MSXGeneralButtonStyle.secondary,
                      size: MSXGeneralButtonSize.s40,
                      expanded: true,
                      onTap: controller.resetDraft,
                    ),
                  ),
                ),
                const SizedBox(width: MSXUIConstants.spacing12),
                Expanded(
                  child: KeyedSubtree(
                    key: MSXConsolePayoutView.searchKey,
                    child: MSXGeneralButton(
                      label: l10n.jc_search,
                      size: MSXGeneralButtonSize.s40,
                      expanded: true,
                      onTap: controller.search,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

/// 一行「标签 …… 当前值 ˅」的轻量下拉。
class _DropdownRow extends StatelessWidget {
  const _DropdownRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: MSXUIConstants.px_28,
        child: Row(
          children: [
            Text(label, style: colors.textThird.s12W400.copyWith(height: 1.3)),
            const Spacer(),
            Text(value, style: colors.textFirst.s14W500.copyWith(height: 1.3)),
            const SizedBox(width: MSXUIConstants.spacing4),
            SvgPicture.asset(
              'assets/images/icon/chevron_down.svg',
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_16,
              theme: SvgTheme(currentColor: colors.textFirst),
            ),
          ],
        ),
      ),
    );
  }
}
