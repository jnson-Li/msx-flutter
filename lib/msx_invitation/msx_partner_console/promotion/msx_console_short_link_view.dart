import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_copy.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_cells.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_create_short_link_sheet.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 推广工具 · 短链接。
class MSXConsoleShortLinkView extends StatelessWidget {
  const MSXConsoleShortLinkView({
    super.key,
    required this.onPerformance,
    this.create,
  });

  /// 「数据表现」：跳转到我的表现 · 短链接
  final VoidCallback onPerformance;
  final MSXConsoleShortLinkController Function()? create;

  static const createKey = Key('partner_console_short_link_create');
  static const performanceKey = Key('partner_console_short_link_performance');
  static const emptyKey = Key('partner_console_short_link_empty');
  static final DateFormat _timeFormat = DateFormat('yyyy-MM-dd HH:mm');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return MSXConsoleControllerScope<MSXConsoleShortLinkController>(
      create: create ?? MSXConsoleShortLinkController.new,
      builder: (context, controller) => ListView(
        padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing40),
        children: [
          MSXConsoleActionRow(
            primaryKey: createKey,
            primaryLabel: l10n.partner_console_create_short_link,
            onPrimary: () =>
                showMSXCreateShortLinkSheet(context, controller: controller),
            secondaryKey: performanceKey,
            secondaryLabel: l10n.partner_console_data_performance,
            onSecondary: onPerformance,
          ),
          Obx(() {
            final status = controller.status.value;
            switch (status) {
              case MSXConsoleLoadStatus.loading:
              case MSXConsoleLoadStatus.error:
                return MSXConsoleStateView(
                  status: status,
                  onRetry: controller.load,
                );
              case MSXConsoleLoadStatus.empty:
                return _emptyCard(context);
              case MSXConsoleLoadStatus.content:
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MSXUIConstants.spacing16,
                  ),
                  child: MSXConsoleScrollTable<MSXShortLinkItem>(
                    rows: controller.links.toList(),
                    columns: _columns(context, controller),
                  ),
                );
            }
          }),
        ],
      ),
    );
  }

  /// 空状态：带描边的卡片里展示暂无数据和创建引导文案。
  Widget _emptyCard(BuildContext context) {
    return MSXConsoleSectionCard(
      key: emptyKey,
      child: Column(
        children: [
          const MSXEmptyDataWidget(top: 72, bottom: MSXUIConstants.spacing4),
          Text(
            context.l10n().partner_console_short_link_empty_hint,
            textAlign: TextAlign.center,
            style: context.cvColors().textThird.s12W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: 72),
        ],
      ),
    );
  }

  List<MSXConsoleTableColumn<MSXShortLinkItem>> _columns(
    BuildContext context,
    MSXConsoleShortLinkController controller,
  ) {
    final l10n = context.l10n();
    return [
      MSXConsoleTableColumn(
        title: l10n.partner_console_name,
        width: 112,
        text: (row) => row.name,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_tab_short_link,
        width: 260,
        text: (row) => row.shortUrl,
        onTap: (row) => copyConsoleText(context, row.shortUrl),
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_target_link,
        width: 220,
        text: (row) => row.targetUrl,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_tab_invite_code,
        width: 104,
        text: (row) => row.inviteCode,
      ),
      MSXConsoleTableColumn(
        title: l10n.remark,
        width: 120,
        text: (row) =>
            row.remark.isEmpty ? MSXConsoleFormat.placeholder : row.remark,
      ),
      MSXConsoleTableColumn(
        title: l10n.partner_console_created_at,
        width: 160,
        text: (row) => _timeFormat.format(row.createdAt),
      ),
      // 操作：编辑（只改名称和备注）、删除（二次确认），与 Web 一致
      MSXConsoleTableColumn(
        title: l10n.partner_console_action,
        width: 120,
        builder: (context, row) => MSXConsoleActionLinks(
          actions: [
            MSXConsoleAction(
              key: editKey(row.id),
              label: l10n.partner_console_edit,
              onTap: () => _edit(context, controller, row),
            ),
            MSXConsoleAction(
              key: deleteKey(row.id),
              label: l10n.partner_console_delete,
              onTap: () => _delete(context, controller, row),
            ),
          ],
        ),
      ),
    ];
  }

  static Key editKey(String id) => Key('partner_console_short_link_edit_$id');
  static Key deleteKey(String id) =>
      Key('partner_console_short_link_delete_$id');

  Future<void> _edit(
    BuildContext context,
    MSXConsoleShortLinkController controller,
    MSXShortLinkItem item,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: context.cvColors().bgMask,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: MSXEditShortLinkSheet(
          item: item,
          controller: controller,
          onClose: () => Navigator.of(sheetContext).pop(),
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    MSXConsoleShortLinkController controller,
    MSXShortLinkItem item,
  ) async {
    final l10n = context.l10n();
    final confirmed = await showMSXConsoleConfirmSheet(
      context,
      title: l10n.partner_console_delete,
      content: l10n.partner_console_delete_short_link_confirm,
      confirmLabel: l10n.partner_console_delete,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    final result = await controller.delete(item.id);
    if (!context.mounted) {
      return;
    }
    if (result == MSXConsoleSubmitResult.success) {
      XCMToast.success(l10n.delete_success);
    } else if (result == MSXConsoleSubmitResult.failed) {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }
}

/// 编辑短链接：只能修改名称和备注，短链接、目标链接和邀请码只读，与 Web 一致。
class MSXEditShortLinkSheet extends StatefulWidget {
  const MSXEditShortLinkSheet({
    super.key,
    required this.item,
    required this.controller,
    required this.onClose,
  });

  final MSXShortLinkItem item;
  final MSXConsoleShortLinkController controller;
  final VoidCallback onClose;

  static const nameKey = Key('partner_console_short_link_edit_name');
  static const remarkKey = Key('partner_console_short_link_edit_remark');

  @override
  State<MSXEditShortLinkSheet> createState() => _MSXEditShortLinkSheetState();
}

class _MSXEditShortLinkSheetState extends State<MSXEditShortLinkSheet> {
  late String _name = widget.item.name;
  late String _remark = widget.item.remark;

  Future<void> _save() async {
    final l10n = context.l10n();
    final result = await widget.controller.updateLink(
      widget.item,
      name: _name,
      remark: _remark,
    );
    if (!mounted) {
      return;
    }
    if (result == MSXConsoleSubmitResult.success) {
      XCMToast.success(l10n.jc_operation_successful);
      widget.onClose();
    } else if (result == MSXConsoleSubmitResult.failed) {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return Obx(
      () => MSXConsoleFormSheet(
        title: l10n.partner_console_edit,
        confirmLabel: l10n.confirm,
        confirmEnabled: _name.trim().isNotEmpty,
        loading: widget.controller.submitting.value,
        onCancel: widget.onClose,
        onConfirm: _save,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSXConsoleFilterField(
              label: l10n.partner_console_name,
              child: MSXConsoleFilterInput(
                key: MSXEditShortLinkSheet.nameKey,
                hint: l10n.partner_console_name_hint,
                value: _name,
                maxLength: MSXPromotionRules.maxNameLength,
                onChanged: (value) => setState(() => _name = value),
              ),
            ),
            MSXConsoleFilterField(
              label: l10n.partner_console_tab_short_link,
              child: MSXConsoleFilterSelectBox(
                text: widget.item.shortUrl,
                hint: widget.item.shortUrl,
                onTap: () {},
              ),
            ),
            MSXConsoleFilterField(
              label: l10n.partner_console_remark_optional,
              child: MSXConsoleFilterInput(
                key: MSXEditShortLinkSheet.remarkKey,
                hint: l10n.partner_console_remark_hint,
                value: _remark,
                maxLength: MSXPromotionRules.maxNameLength,
                onChanged: (value) => setState(() => _remark = value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
