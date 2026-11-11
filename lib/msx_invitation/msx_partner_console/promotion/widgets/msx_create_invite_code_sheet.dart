import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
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

/// 创建邀请码表单：邀请码（4–12 位字母或数字）、备注、合约 / 现货返佣分配和链接预览。
///
/// 与 Web 端一致：邀请码不满足 4–12 位字母或数字时「创建」置灰，
/// 输入过程中格式不正确或邀请码重复时输入框标红并提示，不关闭浮层；
/// 合约和现货的滑块范围分别为 0 ~ 各自的可分配上限，我的占比允许为 0。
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
  static const contractSliderKey =
      Key('partner_console_create_code_contract_slider');
  static const spotSliderKey = Key('partner_console_create_code_spot_slider');

  @override
  State<MSXCreateInviteCodeSheet> createState() =>
      _MSXCreateInviteCodeSheetState();
}

class _MSXCreateInviteCodeSheetState extends State<MSXCreateInviteCodeSheet> {
  String _code = '';
  String _remark = '';

  /// 服务端返回邀请码重复；继续输入后清除
  bool _duplicated = false;

  /// 合约 / 现货滑块档位，上限由接口下发，档位只在上限内有效
  int _contractStep = 0;
  int _spotStep = 0;

  /// 按当前可分配上限和滑块档位得到合约 / 现货分配；上限缺失时滑块不可用
  MSXInviteCodeSplit get _split {
    final allowance = widget.controller.allowance.value;
    return MSXInviteCodeSplit(
      contract: MSXRebateShare(allowance?.contract, _contractStep),
      spot: MSXRebateShare(allowance?.spot, _spotStep),
    );
  }

  Future<void> _create() async {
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
        setState(() => _duplicated = true);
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
    final codeValid = MSXPromotionRules.isValidCode(code);
    // 输入过程中格式不对（例如不足 4 位）立即标红，与 Web 一致；为空时不标红
    final codeError = _duplicated || (code.isNotEmpty && !codeValid);
    return Obx(
      () => MSXConsoleFormSheet(
        title: l10n.partner_console_custom_invite_code_title,
        confirmLabel: l10n.partner_console_create,
        // 邀请码合法即可创建；可分配上限未就绪时没有可提交的比例，保持置灰
        confirmEnabled:
            codeValid && _split.contract.available && _split.spot.available,
        loading: widget.controller.submitting.value,
        onCancel: widget.onClose,
        onConfirm: _create,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSXConsoleFilterField(
              label: l10n.partner_console_tab_invite_code,
              helper: l10n.partner_console_invite_code_hint,
              helperIsError: codeError,
              child: MSXConsoleFilterInput(
                key: MSXCreateInviteCodeSheet.codeInputKey,
                hint: l10n.partner_console_invite_code_hint,
                value: _code,
                maxLength: 12,
                // 只允许字母和数字，并统一转大写，与 Web 一致
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  const _UpperCaseFormatter(),
                ],
                hasError: codeError,
                onChanged: (value) => setState(() {
                  _code = value;
                  _duplicated = false;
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
            // 合约、现货返佣分配：各自独立的滑块，范围 0 ~ 各自的可分配上限
            MSXRebateSplitSlider(
              sliderKey: MSXCreateInviteCodeSheet.contractSliderKey,
              title: l10n.partner_console_contract_rebate_ratio,
              share: _split.contract,
              onChanged: (step) => setState(() => _contractStep = step),
            ),
            MSXRebateSplitSlider(
              sliderKey: MSXCreateInviteCodeSheet.spotSliderKey,
              title: l10n.partner_console_spot_rebate_ratio,
              share: _split.spot,
              onChanged: (step) => setState(() => _spotStep = step),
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

/// 输入内容统一转大写，光标位置保持不变。
class _UpperCaseFormatter extends TextInputFormatter {
  const _UpperCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
