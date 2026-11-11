import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 弹出「创建短链接」浮层，创建成功后关闭并提示。
Future<void> showMSXCreateShortLinkSheet(
  BuildContext context, {
  required MSXConsoleShortLinkController controller,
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
      child: MSXCreateShortLinkSheet(
        controller: controller,
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    ),
  );
}

/// 创建短链接表单：邀请码、名称、域名 + 后缀、目标链接和备注。
///
/// 必填项不完整时「创建」置灰；后缀或目标链接格式不正确时对应输入框标红，不发起请求。
class MSXCreateShortLinkSheet extends StatefulWidget {
  const MSXCreateShortLinkSheet({
    super.key,
    required this.controller,
    required this.onClose,
  });

  final MSXConsoleShortLinkController controller;
  final VoidCallback onClose;

  static const inviteCodeKey = Key('partner_console_short_link_code');
  static const domainKey = Key('partner_console_short_link_domain');
  static const nameKey = Key('partner_console_short_link_name');
  static const suffixKey = Key('partner_console_short_link_suffix');
  static const targetKey = Key('partner_console_short_link_target');

  @override
  State<MSXCreateShortLinkSheet> createState() =>
      _MSXCreateShortLinkSheetState();
}

class _MSXCreateShortLinkSheetState extends State<MSXCreateShortLinkSheet> {
  late MSXShortLinkDraft _draft = MSXShortLinkDraft(
    domain: widget.controller.domains.isEmpty
        ? ''
        : widget.controller.domains.first,
  );
  bool _suffixError = false;
  bool _targetError = false;

  Future<void> _pick({
    required String title,
    required List<String> options,
    required String? selected,
    required ValueChanged<String> onPicked,
  }) async {
    final id = await showMSXConsoleSelectSheet(
      context,
      title: title,
      selectedId: selected,
      defaultId: options.isEmpty ? null : options.first,
      options: [for (final o in options) MSXConsoleOption(id: o, label: o)],
    );
    if (id != null && mounted) {
      setState(() => onPicked(id));
    }
  }

  Future<void> _create() async {
    final l10n = context.l10n();
    final suffixError = !MSXPromotionRules.isValidCode(_draft.suffix);
    final targetError = !MSXPromotionRules.isAllowedTargetUrl(
      _draft.targetUrl,
      _draft.domain,
    );
    if (suffixError || targetError) {
      setState(() {
        _suffixError = suffixError;
        _targetError = targetError;
      });
      if (targetError) {
        XCMToast.error(l10n.partner_console_target_link_invalid);
      }
      return;
    }
    final result = await widget.controller.createShortLink(_draft);
    if (!mounted) {
      return;
    }
    switch (result) {
      case MSXConsoleSubmitResult.success:
        XCMToast.success(l10n.partner_console_short_link_created);
        widget.onClose();
        break;
      case MSXConsoleSubmitResult.duplicated:
        setState(() => _suffixError = true);
        XCMToast.error(l10n.COSMOS_1032);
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
    final l10n = context.l10n();
    return Obx(
      () => MSXConsoleFormSheet(
        title: l10n.partner_console_create_short_link,
        confirmLabel: l10n.partner_console_create,
        confirmEnabled: MSXPromotionRules.isDraftComplete(_draft),
        loading: widget.controller.submitting.value,
        onCancel: widget.onClose,
        onConfirm: _create,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSXConsoleFilterField(
              label: l10n.partner_console_tab_invite_code,
              child: MSXConsoleFilterSelectBox(
                key: MSXCreateShortLinkSheet.inviteCodeKey,
                text: _draft.inviteCode,
                hint: l10n.partner_console_select_invite_code,
                onTap: () => _pick(
                  title: l10n.partner_console_tab_invite_code,
                  options: widget.controller.inviteCodes,
                  selected: _draft.inviteCode,
                  onPicked: (code) =>
                      _draft = _draft.copyWith(inviteCode: code),
                ),
              ),
            ),
            MSXConsoleFilterField(
              label: l10n.partner_console_name,
              child: MSXConsoleFilterInput(
                key: MSXCreateShortLinkSheet.nameKey,
                hint: l10n.partner_console_name_hint,
                value: _draft.name,
                maxLength: MSXPromotionRules.maxNameLength,
                onChanged: (value) =>
                    setState(() => _draft = _draft.copyWith(name: value)),
              ),
            ),
            // 短链接：先选域名，再填后缀，规则说明在后缀输入框下方
            MSXConsoleFilterField(
              label: l10n.partner_console_tab_short_link,
              helper: l10n.partner_console_short_suffix_rule,
              helperIsError: _suffixError,
              child: Column(
                children: [
                  MSXConsoleFilterSelectBox(
                    key: MSXCreateShortLinkSheet.domainKey,
                    text: _draft.domain,
                    hint: l10n.partner_console_tab_short_link,
                    onTap: () => _pick(
                      title: l10n.partner_console_tab_short_link,
                      options: widget.controller.domains,
                      selected: _draft.domain,
                      onPicked: (domain) =>
                          _draft = _draft.copyWith(domain: domain),
                    ),
                  ),
                  const SizedBox(height: 12),
                  MSXConsoleFilterInput(
                    key: MSXCreateShortLinkSheet.suffixKey,
                    hint: l10n.partner_console_short_suffix_hint,
                    value: _draft.suffix,
                    maxLength: 12,
                    hasError: _suffixError,
                    onChanged: (value) => setState(() {
                      _draft = _draft.copyWith(suffix: value);
                      _suffixError = false;
                    }),
                  ),
                ],
              ),
            ),
            MSXConsoleFilterField(
              label: l10n.partner_console_target_link,
              helper: _targetError
                  ? l10n.partner_console_target_link_invalid
                  : null,
              helperIsError: _targetError,
              child: MSXConsoleFilterInput(
                key: MSXCreateShortLinkSheet.targetKey,
                hint: l10n.partner_console_target_link_hint,
                value: _draft.targetUrl,
                keyboardType: TextInputType.url,
                hasError: _targetError,
                onChanged: (value) => setState(() {
                  _draft = _draft.copyWith(targetUrl: value);
                  _targetError = false;
                }),
              ),
            ),
            MSXConsoleFilterField(
              label: l10n.partner_console_remark_optional,
              child: MSXConsoleFilterInput(
                hint: l10n.partner_console_remark_hint,
                value: _draft.remark,
                maxLength: MSXPromotionRules.maxRemarkLength,
                onChanged: (value) =>
                    setState(() => _draft = _draft.copyWith(remark: value)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
