import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_rebate_split_slider.dart';

/// 弹出「自定义邀请码」浮层，创建成功后关闭并提示。
Future<void> showMSXCreateInviteCodeSheet(
  BuildContext context, {
  required MSXConsoleInviteCodeController controller,
  required String linkPrefix,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: MSXCreateInviteCodeSheet(
        controller: controller,
        linkPrefix: linkPrefix,
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    ),
  );
}

/// 创建邀请码表单：邀请码（4–12 位字母或数字）、备注、返佣分配和链接预览。
///
/// 与 Web 端一致：邀请码为空或我的占比为 0 时「创建」置灰；
/// 格式不正确或邀请码重复时输入框标红并提示，不关闭浮层。
class MSXCreateInviteCodeSheet extends StatefulWidget {
  const MSXCreateInviteCodeSheet({
    super.key,
    required this.controller,
    required this.linkPrefix,
    required this.onClose,
  });

  final MSXConsoleInviteCodeController controller;

  /// 邀请链接前缀，后面直接拼接邀请码
  final String linkPrefix;
  final VoidCallback onClose;

  static const codeInputKey = Key('partner_console_create_code_input');
  static const remarkInputKey = Key('partner_console_create_code_remark');

  @override
  State<MSXCreateInviteCodeSheet> createState() =>
      _MSXCreateInviteCodeSheetState();
}

class _MSXCreateInviteCodeSheetState extends State<MSXCreateInviteCodeSheet> {
  String _code = '';
  String _remark = '';
  bool _showError = false;
  MSXInviteCodeSplit _split = MSXInviteCodeSplit();

  Future<void> _create() async {
    if (!MSXPromotionRules.isValidCode(_code)) {
      setState(() => _showError = true);
      return;
    }
    final l10n = context.l10n();
    final result = await widget.controller.createInviteCode(
      code: _code,
      remark: _remark,
      split: _split,
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case MSXConsoleSubmitResult.success:
        XCMToast.success(l10n.partner_console_invite_code_created);
        widget.onClose();
        break;
      case MSXConsoleSubmitResult.duplicated:
        setState(() => _showError = true);
        XCMToast.error(l10n.COSMOS_1031);
        break;
      case MSXConsoleSubmitResult.failed:
        XCMToast.error(l10n.partner_console_operation_failed);
        break;
      case MSXConsoleSubmitResult.ignored:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final code = _code.trim();
    return Obx(
      () => MSXConsoleFormSheet(
        title: l10n.partner_console_custom_invite_code_title,
        confirmLabel: l10n.partner_console_create,
        confirmEnabled: code.isNotEmpty && _split.canSubmit,
        loading: widget.controller.submitting.value,
        onCancel: widget.onClose,
        onConfirm: _create,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSXConsoleFilterField(
              label: l10n.partner_console_tab_invite_code,
              helper: l10n.partner_console_invite_code_hint,
              helperIsError: _showError,
              child: MSXConsoleFilterInput(
                key: MSXCreateInviteCodeSheet.codeInputKey,
                hint: l10n.partner_console_invite_code_hint,
                value: _code,
                maxLength: 12,
                hasError: _showError,
                onChanged: (value) => setState(() {
                  _code = value;
                  _showError = false;
                }),
              ),
            ),
            MSXConsoleFilterField(
              label: l10n.partner_console_remark_optional,
              child: MSXConsoleFilterInput(
                key: MSXCreateInviteCodeSheet.remarkInputKey,
                hint: l10n.partner_console_remark_hint,
                value: _remark,
                maxLength: MSXPromotionRules.maxRemarkLength,
                onChanged: (value) => setState(() => _remark = value),
              ),
            ),
            _AllowanceHint(allowance: widget.controller.allowance.value),
            MSXRebateSplitSlider(
              title: l10n.partner_console_my_rebate_rate,
              split: _split,
              onChanged: (percent) =>
                  setState(() => _split = MSXInviteCodeSplit(percent)),
            ),
            // 邀请链接预览：随输入的邀请码实时更新
            Container(
              padding: const EdgeInsets.all(MSXUIConstants.spacing16),
              decoration: BoxDecoration(
                border: Border.all(
                  color: colors.borderDefault,
                  width: MSXUIConstants.px_1,
                ),
                borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.partner_console_invite_link,
                    style: colors.textThird.s12W400.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: MSXUIConstants.spacing12),
                  Text(
                    '${widget.linkPrefix}${code.toUpperCase()}',
                    style: colors.textFirst.s14W400.copyWith(height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 分配说明：我当前的合约 / 现货返佣比例，滑块在这两个比例内按占比分给好友。
class _AllowanceHint extends StatelessWidget {
  const _AllowanceHint({required this.allowance});

  final MSXRebateAllowance? allowance;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final style = colors.textThird.s12W400.copyWith(height: 1.3);
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing12),
      child: Wrap(
        spacing: MSXUIConstants.spacing16,
        runSpacing: MSXUIConstants.spacing4,
        children: [
          Text(
            '${l10n.partner_console_contract_rebate_ratio} '
            '${MSXConsoleFormat.percentPlain(allowance?.contract)}',
            style: style,
          ),
          Text(
            '${l10n.partner_console_spot_rebate_ratio} '
            '${MSXConsoleFormat.percentPlain(allowance?.spot)}',
            style: style,
          ),
        ],
      ),
    );
  }
}
