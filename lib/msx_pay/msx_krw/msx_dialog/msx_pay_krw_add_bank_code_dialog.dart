import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_tools.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';

void showKrwAddBankCardCodeDialog(
    BuildContext context, void Function(BuildContext sheetContext, String code) onConfirm) {
  late BuildContext sheetContext;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      sheetContext = context;
      return MSX_EnterCodeContent(
        sheetContext: context,
        onConfirm: onConfirm,
      );
    },
  );
}

class MSX_EnterCodeContent extends StatefulWidget {
  final BuildContext sheetContext;

  const MSX_EnterCodeContent({
    super.key,
    required this.sheetContext,
    required this.onConfirm,
  });

  final void Function(BuildContext sheetContext, String code) onConfirm; // 👈 保存回调函数

  @override
  State<MSX_EnterCodeContent> createState() => MSX_EnterCodeContentState();
}

class MSX_EnterCodeContentState extends State<MSX_EnterCodeContent> {
  final TextEditingController _codeController = TextEditingController();

  FilteringTextInputFormatter _numbersOnlyFormatter =
      FilteringTextInputFormatter.allow(RegExp(r'[0-9]'));

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool get isCodeValid => _codeController.text.length == 3;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              height: 6.0,
            ),
            SizedBox(
              height: 3.0,
              width: 31,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
            const SizedBox(
              height: 3.0,
            ),
            const SizedBox(
              height: 14,
            ),
            // 标题
            Align(
                child: Text(
                  context.l10n().msx_pay_krw_submitCode,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 26 / 18,
                      color: context.cvColors().textFirst),
                ),
                alignment: AlignmentDirectional.centerStart),
            const SizedBox(
              height: 24,
            ), // 内容选项
            // Code码标签
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  context.l10n().msx_pay_krw_code,
                  style: context.cvColors().textFirst.s14W400,
                )),
            const SizedBox(height: 4),
            // 输入框
            Container(
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 3,
                readOnly: true,
                showCursor: true,
                inputFormatters: [_numbersOnlyFormatter],
                style: context.cvColors().textFirst.s14W500,
                decoration: InputDecoration(
                  hintText: context.l10n().msx_pay_krw_enterCode,
                  hintStyle: context.cvColors().textSecond.s14W500,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  counterText: '',
                ),
                onChanged: (value) {
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: 20),

            // 说明文字
            Text(
              context.l10n().msx_pay_krw_accountVerificationNotice,
              style: context.cvColors().textThird.s12W400,
            ),
            const SizedBox(height: MSXUIConstants.px_16),
            Container(child: MSXPayCustomNumericKeyword(
              _codeController,
              buttonColor: context.cvColors().bgFirst,
              onChanged: (value) {
                String text = getTextFromKeyword(_codeController.text, value,
                    maxDecimalDigits: 0);
                _codeController.text =
                    text.length > 3 ? text.substring(0, 3) : text;
                setState(() {});
              },
            )),
            const SizedBox(height: MSXUIConstants.px_12),
            // 按钮组
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(29),
                      ),
                      child: Text(
                        context.l10n().cancel,
                        style: context.cvColors().textFirst.s16W500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      if (isCodeValid) {
                        widget.onConfirm(widget.sheetContext, _codeController.text);
                      }
                      // Navigator.of(context).pop();
                    },
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                      decoration: BoxDecoration(
                        color: isCodeValid
                            ? context.cvColors().main
                            : context.cvColors().bgDisable,
                        borderRadius: BorderRadius.circular(29),
                      ),
                      child: Text(
                        context.l10n().submint,
                        style: isCodeValid
                            ? context.cvColors().textInverseMain.s16W500
                            : context.cvColors().textDisable.s16W500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Platform.isIOS ? const SizedBox(height: 20) : const SizedBox(height: 0),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
