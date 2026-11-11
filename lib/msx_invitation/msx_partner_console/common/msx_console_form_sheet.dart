import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 表单浮层：标题、可滚动的字段区和底部「取消 + 主按钮」。
///
/// 主按钮在 [confirmEnabled] 为 false 时置灰，[loading] 时展示加载态并阻止重复提交。
class MSXConsoleFormSheet extends StatelessWidget {
  const MSXConsoleFormSheet({
    super.key,
    required this.title,
    required this.child,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.confirmEnabled = true,
    this.loading = false,
  });

  final String title;
  final Widget child;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final bool confirmEnabled;
  final bool loading;

  static const cancelKey = Key('partner_console_form_cancel');
  static const confirmKey = Key('partner_console_form_confirm');

  @override
  Widget build(BuildContext context) {
    final maxBodyHeight = MediaQuery.sizeOf(context).height * 0.6;
    return MSXModal(
      title: title,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      onClose: onCancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxBodyHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.spacing16,
              ),
              child: child,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(MSXUIConstants.spacing16),
            child: Row(
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: cancelKey,
                    child: MSXGeneralButton(
                      label: context.l10n().cancel,
                      style: MSXGeneralButtonStyle.secondary,
                      size: MSXGeneralButtonSize.s40,
                      expanded: true,
                      onTap: onCancel,
                    ),
                  ),
                ),
                const SizedBox(width: MSXUIConstants.spacing12),
                Expanded(
                  child: KeyedSubtree(
                    key: confirmKey,
                    child: MSXGeneralButton(
                      label: confirmLabel,
                      size: MSXGeneralButtonSize.s40,
                      expanded: true,
                      enabled: confirmEnabled,
                      loading: loading,
                      onTap: onConfirm,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 弹出单字段文本编辑浮层，确定时返回去掉首尾空格的内容；取消返回 null。
Future<String?> showMSXConsoleTextSheet(
  BuildContext context, {
  required String title,
  required String label,
  required String hint,
  String initial = '',
  int maxLength = 100,
  int maxLines = 1,
  bool allowEmpty = true,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: MSXConsoleTextSheet(
        title: title,
        label: label,
        hint: hint,
        initial: initial,
        maxLength: maxLength,
        maxLines: maxLines,
        allowEmpty: allowEmpty,
        onCancel: () => Navigator.of(sheetContext).pop(),
        onConfirm: (value) => Navigator.of(sheetContext).pop(value),
      ),
    ),
  );
}

/// 单字段文本编辑：输入框下方展示字数统计，[allowEmpty] 为 false 时空内容不可确定。
class MSXConsoleTextSheet extends StatefulWidget {
  const MSXConsoleTextSheet({
    super.key,
    required this.title,
    required this.label,
    required this.hint,
    required this.initial,
    required this.maxLength,
    required this.maxLines,
    required this.allowEmpty,
    required this.onCancel,
    required this.onConfirm,
  });

  final String title;
  final String label;
  final String hint;
  final String initial;
  final int maxLength;
  final int maxLines;
  final bool allowEmpty;
  final VoidCallback onCancel;
  final ValueChanged<String> onConfirm;

  @override
  State<MSXConsoleTextSheet> createState() => _MSXConsoleTextSheetState();
}

class _MSXConsoleTextSheetState extends State<MSXConsoleTextSheet> {
  late String _value = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final canConfirm = widget.allowEmpty || _value.trim().isNotEmpty;
    return MSXConsoleFormSheet(
      title: widget.title,
      confirmLabel: l10n.jc_sure,
      confirmEnabled: canConfirm,
      onCancel: widget.onCancel,
      onConfirm: () => widget.onConfirm(_value.trim()),
      child: MSXConsoleFilterField(
        label: widget.label,
        helper: l10n.partner_console_char_count(
          _value.characters.length,
          widget.maxLength,
        ),
        child: MSXConsoleFilterInput(
          hint: widget.hint,
          value: _value,
          maxLength: widget.maxLength,
          maxLines: widget.maxLines,
          onChanged: (value) => setState(() => _value = value),
        ),
      ),
    );
  }
}
