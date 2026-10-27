import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 编辑自选删除二次确认弹窗，还原 Figma「行情-自选 · 移除二次确认」
///
/// 卡片宽 312、圆角 12；标题与正文同为主文字色，间距 24；
/// 页脚为取消（secondary）+ 删除（red）两个 40 胶囊按钮，间距 12。
class MSXFavEditDeleteConfirmDialog extends StatelessWidget {
  const MSXFavEditDeleteConfirmDialog({
    super.key,
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  static const cancelButtonKey = Key('msx_fav_edit_delete_cancel');
  static const confirmButtonKey = Key('msx_fav_edit_delete_confirm');

  static const width = 312.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 卡片：内容区（标题 + 正文）在上，双按钮页脚在下
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.layerModel,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 内容区：顶部 20 + 8，左右 16，底部 12
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing20 + MSXUIConstants.spacing8,
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n().fav_edit_remove_title,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s18W500.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: MSXUIConstants.spacing24),
                  Text(
                    context.l10n().fav_edit_remove_confirm_desc,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s14W400.copyWith(height: 1.3),
                  ),
                ],
              ),
            ),
            // 页脚：取消在左、删除在右，等宽平分
            Padding(
              padding: const EdgeInsets.all(MSXUIConstants.spacing16),
              child: Row(
                children: [
                  Expanded(
                    child: KeyedSubtree(
                      key: cancelButtonKey,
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
                      key: confirmButtonKey,
                      child: MSXGeneralButton(
                        label: context.l10n().jc_delete,
                        style: MSXGeneralButtonStyle.red,
                        size: MSXGeneralButtonSize.s40,
                        expanded: true,
                        onTap: onConfirm,
                      ),
                    ),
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

/// 弹出删除二次确认；点击删除返回 true，取消或点击遮罩返回 false
Future<bool> showFavEditDeleteConfirmDialog(BuildContext context) async {
  final confirmed = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.cvColors().bgMask,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, __) {
      return SafeArea(
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: MSXFavEditDeleteConfirmDialog(
              onCancel: () => Navigator.of(dialogContext).pop(false),
              onConfirm: () => Navigator.of(dialogContext).pop(true),
            ),
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
