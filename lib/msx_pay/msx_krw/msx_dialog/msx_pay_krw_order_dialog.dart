import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

/// 显示自定义确认弹框
///
/// [context] 上下文
/// [title] 标题
/// [content] 内容文字
/// [checkboxText] 复选框文字（可选）
/// [confirmText] 确认按钮文字
/// [cancelText] 取消按钮文字
/// [onConfirm] 确认回调
/// [onCancel] 取消回调（可选）
/// [requireCheckbox] 是否需要勾选复选框才能确认（默认true）
Future<void> showCheckBoxDialog({
  required BuildContext context,
  required String title,
  required String content,
  String? checkboxText,
  String? confirmText,
  String? cancelText,
  VoidCallback? onConfirm,
  VoidCallback? onCancel,
  bool requireCheckbox = true,
}) {
  return showDialog(
    context: context,
    builder: (context) => MSXCustomConfirmationDialog(
      title: title,
      content: content,
      checkboxText: checkboxText,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
      requireCheckbox: requireCheckbox,
    ),
  );
}

class MSXCustomConfirmationDialog extends StatefulWidget {
  final String title;
  final String content;
  final String? checkboxText;
  final String? confirmText;
  final String? cancelText;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final bool requireCheckbox;

  const MSXCustomConfirmationDialog({
    Key? key,
    required this.title,
    required this.content,
    this.checkboxText,
    this.confirmText,
    this.cancelText,
    this.onConfirm,
    this.onCancel,
    this.requireCheckbox = true,
  }) : super(key: key);

  @override
  State<MSXCustomConfirmationDialog> createState() =>
      MSX_CustomConfirmationDialogState();
}

class MSX_CustomConfirmationDialogState extends State<MSXCustomConfirmationDialog> {
  bool _isChecked = false;

  bool get _canConfirm {
    // 如果没有复选框或不需要复选框，直接返回true
    if (widget.checkboxText == null || !widget.requireCheckbox) {
      return true;
    }
    // 如果有复选框且需要勾选，返回复选框状态
    return _isChecked;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
      ),
      child: Container(
        padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 标题
            Text(
              widget.title,
              style: context.cvColors().textFirst.s18W600
            ),
            const SizedBox(height: MSXUIConstants.px_12),
            // 内容
            Text(
              widget.content,
              style: context.cvColors().textFirst.s14W400,
              textAlign: TextAlign.center,
            ),

            // 复选框（如果有）
            if (widget.checkboxText != null) ...[
              const SizedBox(height: MSXUIConstants.px_24),
              InkWell(
                onTap: (){
                  setState(() {
                    _isChecked =!_isChecked;
                  });
                },
                child:   Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    MSXCheckboxView(
                      value: _isChecked,
                      size:12,
                      paddingTop:0,
                      title: '',
                      textStyle:context.cvColors().textFirst.s12W400,
                      onChanged: (value) {
                        setState(() {
                          _isChecked = !_isChecked;
                        });
                      },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4.0),
                        child: Text(
                          widget.checkboxText??'',
                          style: context.cvColors().textFirst.s12W400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            // 按钮组
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onCancel?.call();
                    },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(double.infinity,MSXUIConstants.px_40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      backgroundColor: context.cvColors().bgSecond
                    ),
                    child: Text(
                      widget.cancelText??context.l10n().cancel,
                      style: context.cvColors().textFirst.s14W500,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _canConfirm
                        ? () {
                            Navigator.of(context).pop();
                            widget.onConfirm?.call();
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity,MSXUIConstants.px_40),
                      backgroundColor: _canConfirm
                          ? context.cvColors().textFirst
                          : context.cvColors().bgDisable,
                      foregroundColor: _canConfirm
                          ? context.cvColors().textFirst
                          : const Color(0xFFCCCCCC),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      disabledBackgroundColor:context.cvColors().bgDisable,
                      disabledForegroundColor: const Color(0xFFCCCCCC),
                    ),
                    child: Text(
                      widget.confirmText??context.l10n().confirm,
                      style:_canConfirm?context.cvColors().textInverseMain.s14W500:context.cvColors().textDisable.s14W500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
