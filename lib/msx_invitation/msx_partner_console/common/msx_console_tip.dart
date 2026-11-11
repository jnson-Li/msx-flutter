import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

/// 字段说明底部弹窗：标题为字段名，正文为说明文案（文案与 Web 合伙人后台一致）。
///
/// 与后台其他浮层一致：顶部拖拽横条，不带右上角关闭；点底部「好的」、遮罩或下滑关闭。
Future<void> showMSXConsoleTipSheet(
  BuildContext context, {
  required String title,
  required String content,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXConsoleTipPanel(
      title: title,
      content: content,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

/// 二次确认浮层：标题 + 说明 + 取消 / 确认，例如删除邀请码、删除短链接。
///
/// 点确认返回 true，取消或关闭返回 false。
Future<bool> showMSXConsoleConfirmSheet(
  BuildContext context, {
  required String title,
  required String content,
  required String confirmLabel,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXConsoleFormSheet(
      title: title,
      confirmLabel: confirmLabel,
      onCancel: () => Navigator.of(sheetContext).pop(false),
      onConfirm: () => Navigator.of(sheetContext).pop(true),
      child: Text(
        content,
        key: MSXConsoleTipPanel.contentKey,
        style: sheetContext.cvColors().textSecond.s14W400.copyWith(height: 1.5),
      ),
    ),
  );
  return result ?? false;
}

/// 说明弹窗内容。
class MSXConsoleTipPanel extends StatelessWidget {
  const MSXConsoleTipPanel({
    super.key,
    required this.title,
    required this.content,
    required this.onClose,
  });

  final String title;
  final String content;
  final VoidCallback onClose;

  static const contentKey = Key('partner_console_tip_content');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return MSXModal(
      title: title,
      showClose: false,
      showDragHandle: true,
      confirmText: context.l10n().ok,
      onConfirm: onClose,
      onClose: onClose,
      // 正文撑满宽度并左对齐，左右留 16 与标题对齐，避免 MSXModal 默认把较短的内容居中
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MSXUIConstants.spacing16,
          0,
          MSXUIConstants.spacing16,
          MSXUIConstants.spacing8,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            content,
            key: contentKey,
            textAlign: TextAlign.start,
            style: colors.textSecond.s14W400.copyWith(height: 1.5),
          ),
        ),
      ),
    );
  }
}

/// 字段名旁的 12 号说明图标，点击弹出 [showMSXConsoleTipSheet]。
class MSXConsoleInfoIcon extends StatelessWidget {
  const MSXConsoleInfoIcon({
    super.key,
    required this.title,
    required this.content,
  });

  final String title;
  final String content;

  static const asset = 'assets/images/icon/circle_outline_info.svg';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          showMSXConsoleTipSheet(context, title: title, content: content),
      // 图标只有 12 号，四周留出点击热区
      child: Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing4),
        child: SvgPicture.asset(
          asset,
          width: MSXUIConstants.px_12,
          height: MSXUIConstants.px_12,
          theme: SvgTheme(currentColor: context.cvColors().textThird),
        ),
      ),
    );
  }
}
