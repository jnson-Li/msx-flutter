import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_copy.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_cells.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_create_invite_code_sheet.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// 推广工具 · 邀请码。
class MSXConsoleInviteCodeView extends StatelessWidget {
  const MSXConsoleInviteCodeView({
    super.key,
    required this.onPerformance,
    this.create,
  });

  /// 「数据表现」：跳转到我的表现 · 邀请码
  final VoidCallback onPerformance;
  final MSXConsoleInviteCodeController Function()? create;

  static const createKey = Key('partner_console_invite_code_create');
  static const performanceKey = Key('partner_console_invite_code_performance');

  static Key setDefaultKey(String id) =>
      Key('partner_console_invite_code_default_$id');
  static Key deleteKey(String id) =>
      Key('partner_console_invite_code_delete_$id');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    return MSXConsoleControllerScope<MSXConsoleInviteCodeController>(
      create: create ?? MSXConsoleInviteCodeController.new,
      builder: (context, controller) => ListView(
        padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing40),
        children: [
          MSXConsoleActionRow(
            primaryKey: createKey,
            primaryLabel: l10n.partner_console_create_invite_code,
            onPrimary: () => showMSXCreateInviteCodeSheet(
              context,
              controller: controller,
              linkPrefix: _linkPrefix(controller.codes),
            ),
            secondaryKey: performanceKey,
            secondaryLabel: l10n.partner_console_data_performance,
            onSecondary: onPerformance,
          ),
          Obx(() {
            final status = controller.status.value;
            if (status != MSXConsoleLoadStatus.content) {
              return MSXConsoleStateView(
                  status: status, onRetry: controller.load);
            }
            return Column(
              children: [
                for (final item in controller.codes) ...[
                  _InviteCodeCard(
                    key: ValueKey('invite_code_${item.id}'),
                    item: item,
                    controller: controller,
                  ),
                  const SizedBox(height: MSXUIConstants.spacing12),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }

  /// 从已有邀请链接推导链接前缀（去掉末尾的邀请码），用于新建时的链接预览。
  static String _linkPrefix(List<MSXInviteCodeItem> codes) {
    for (final item in codes) {
      if (item.link.endsWith(item.code)) {
        return item.link.substring(0, item.link.length - item.code.length);
      }
    }
    return '';
  }
}

/// 邀请码卡片：邀请码 + 复制、返佣比例、备注（可原地编辑）、邀请链接和复制按钮。
class _InviteCodeCard extends StatefulWidget {
  const _InviteCodeCard({
    super.key,
    required this.item,
    required this.controller,
  });

  final MSXInviteCodeItem item;
  final MSXConsoleInviteCodeController controller;

  @override
  State<_InviteCodeCard> createState() => _InviteCodeCardState();
}

class _InviteCodeCardState extends State<_InviteCodeCard> {
  bool _editing = false;
  late String _remarkDraft = widget.item.remark;

  static const editIcon = 'assets/images/icon/edit_simple_line.svg';

  Future<void> _saveRemark() async {
    final l10n = context.l10n();
    final result =
        await widget.controller.saveRemark(widget.item.id, _remarkDraft);
    if (!mounted) {
      return;
    }
    if (result == MSXConsoleSubmitResult.success) {
      setState(() => _editing = false);
      XCMToast.success(l10n.partner_console_remark_saved);
    } else if (result == MSXConsoleSubmitResult.failed) {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }

  /// 设为默认：成功后提示「xxx 已设置为默认邀请方案」，与 Web 一致
  Future<void> _setDefault() async {
    final l10n = context.l10n();
    final result = await widget.controller.setDefault(widget.item.id);
    if (!mounted) {
      return;
    }
    if (result == MSXConsoleSubmitResult.success) {
      XCMToast.success(
          l10n.partner_console_set_default_success(widget.item.code));
    } else if (result == MSXConsoleSubmitResult.failed) {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }

  /// 删除前二次确认，文案带邀请码和备注
  Future<void> _delete() async {
    final l10n = context.l10n();
    final item = widget.item;
    final confirmed = await showMSXConsoleConfirmSheet(
      context,
      title: l10n.partner_console_delete,
      content: l10n.partner_console_delete_invite_code_confirm(
        item.code,
        item.remark.isEmpty ? MSXConsoleFormat.placeholder : item.remark,
      ),
      confirmLabel: l10n.partner_console_delete,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final result = await widget.controller.delete(item.id);
    if (!mounted) {
      return;
    }
    if (result == MSXConsoleSubmitResult.success) {
      XCMToast.success(l10n.delete_success);
    } else if (result == MSXConsoleSubmitResult.failed) {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final item = widget.item;
    return MSXConsoleSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.code,
                  style: colors.textFirst.s20W500.copyWith(height: 1.3),
                ),
              ),
              MSXConsoleCopyButton(text: item.code, size: 20),
            ],
          ),
          // 非默认邀请码可设为默认或删除，默认邀请码不展示操作，与 Web 一致
          if (!item.isDefault) ...[
            const SizedBox(height: MSXUIConstants.spacing8),
            MSXConsoleActionLinks(
              actions: [
                MSXConsoleAction(
                  key: MSXConsoleInviteCodeView.setDefaultKey(item.id),
                  label: l10n.partner_console_set_default,
                  onTap: _setDefault,
                ),
                MSXConsoleAction(
                  key: MSXConsoleInviteCodeView.deleteKey(item.id),
                  label: l10n.partner_console_delete,
                  onTap: _delete,
                ),
              ],
            ),
          ],
          const SizedBox(height: MSXUIConstants.spacing12),
          const MSXCommonDividerLine(lineHeight: MSXUIConstants.px_1),
          const SizedBox(height: MSXUIConstants.spacing12),
          // 返佣比例区域：标题带「合约/现货」，值按「合约%/现货%」展示，与 Web 邀请码列表一致
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _RateColumn(
                  label: l10n.partner_console_my_rebate_rate_pair,
                  value: _ratePair(item.myFutureRate, item.mySpotRate),
                ),
              ),
              Expanded(
                child: _RateColumn(
                  label: l10n.partner_console_invitee_rebate_rate_pair,
                  value: _ratePair(item.friendFutureRate, item.friendSpotRate),
                ),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          const MSXCommonDividerLine(lineHeight: MSXUIConstants.px_1),
          const SizedBox(height: MSXUIConstants.spacing12),
          _editing ? _remarkEditor(context) : _remarkRow(context),
          const SizedBox(height: MSXUIConstants.spacing16),
          Text(
            l10n.partner_console_invite_link,
            style: colors.textThird.s12W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: MSXUIConstants.spacing8),
          Text(item.link,
              style: colors.textFirst.s14W400.copyWith(height: 1.3)),
          const SizedBox(height: MSXUIConstants.spacing12),
          MSXGeneralButton(
            label: l10n.partner_console_copy_invite_link,
            style: MSXGeneralButtonStyle.secondary,
            size: MSXGeneralButtonSize.s40,
            expanded: true,
            onTap: () => copyConsoleText(context, item.link),
          ),
        ],
      ),
    );
  }

  /// 合约 / 现货比例拼接为「合约%/现货%」，复用 Decimal 百分比格式化（0.5 → 50.00%）。
  String _ratePair(String future, String spot) =>
      '${MSXConsoleFormat.percentRounded(future)}/'
      '${MSXConsoleFormat.percentRounded(spot)}';

  /// 备注展示行：未填写时展示占位符，右侧编辑图标进入编辑态。
  Widget _remarkRow(BuildContext context) {
    final colors = context.cvColors();
    final remark = widget.item.remark;
    return Row(
      children: [
        Text(
          context.l10n().remark,
          style: colors.textThird.s12W400.copyWith(height: 1.3),
        ),
        const SizedBox(width: MSXUIConstants.spacing12),
        Expanded(
          child: Text(
            remark.isEmpty ? MSXConsoleFormat.placeholder : remark,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: colors.textFirst.s14W400.copyWith(height: 1.3),
          ),
        ),
        const SizedBox(width: MSXUIConstants.spacing8),
        GestureDetector(
          key: const Key('partner_console_invite_code_edit_remark'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            _remarkDraft = remark;
            _editing = true;
          }),
          child: SvgPicture.asset(
            editIcon,
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            theme: SvgTheme(currentColor: colors.textFirst),
          ),
        ),
      ],
    );
  }

  /// 备注编辑态：输入框 + 字数统计，键盘完成或点保存提交。
  Widget _remarkEditor(BuildContext context) {
    final l10n = context.l10n();
    return MSXConsoleFilterField(
      label: l10n.remark,
      helper: l10n.partner_console_char_count(
        _remarkDraft.characters.length,
        MSXPromotionRules.maxRemarkLength,
      ),
      child: Row(
        children: [
          Expanded(
            child: MSXConsoleFilterInput(
              key: const Key('partner_console_invite_code_remark_input'),
              hint: l10n.partner_console_remark_hint,
              value: _remarkDraft,
              maxLength: MSXPromotionRules.maxRemarkLength,
              onChanged: (value) => setState(() => _remarkDraft = value),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
          KeyedSubtree(
            key: const Key('partner_console_invite_code_save_remark'),
            child: Obx(
              () => MSXGeneralButton(
                label: l10n.save,
                size: MSXGeneralButtonSize.s40,
                loading: widget.controller.submitting.value,
                onTap: _saveRemark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RateColumn extends StatelessWidget {
  const _RateColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: colors.textThird.s12W400.copyWith(height: 1.3)),
        const SizedBox(height: MSXUIConstants.spacing8),
        // 「合约%/现货%」两个值较长，半宽列放不下时整体缩小，不换行
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              maxLines: 1,
              style: colors.textFirst.s16W500.copyWith(height: 1.3)),
        ),
      ],
    );
  }
}
