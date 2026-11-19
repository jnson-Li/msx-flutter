import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 划转页「选择账户」新弹层单条选项。
///
/// 对应 Figma「选择账户 · APP完整浮层」：左对齐账户名、可选灰色「未开通」标签、
/// 选中项右侧对勾。与旧居中 ActionSheet 样式分离，避免改坏旧弹层。
class MSXTransferAccountOption {
  const MSXTransferAccountOption({
    required this.accountValue,
    required this.label,
    this.showNotActivatedTag = false,
    this.selected = false,
  });

  /// 账户枚举 value，选中后回传给划转页。
  final String accountValue;

  /// 展示文案，例如币币现货、资金账户。
  final String label;

  /// 是否在账户名右侧展示灰色「未开通」标签。
  final bool showNotActivatedTag;

  /// 当前选中项；为 true 时右侧显示对勾。
  final bool selected;
}

/// 弹出划转账户选择浮层。样式对齐 Figma 单行灰标签方案。
Future<void> showMSXTransferAccountSheet(
  BuildContext context, {
  required List<MSXTransferAccountOption> options,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    builder: (sheetContext) {
      return MSXTransferAccountSheet(
        options: options,
        onSelected: (accountValue) {
          Navigator.of(sheetContext).pop();
          onSelected(accountValue);
        },
      );
    },
  );
}

/// 划转账户选择浮层内容：拖动条、标题、左对齐账户列表。
class MSXTransferAccountSheet extends StatelessWidget {
  const MSXTransferAccountSheet({
    super.key,
    required this.options,
    required this.onSelected,
  });

  final List<MSXTransferAccountOption> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 结构：顶部圆角面板 → 拖动条 → 标题「选择账户」→ 账户列表 → 底部安全区。
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgFirst,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.radius12),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: MSXUIConstants.spacing12),
            Center(
              child: Container(
                width: 31,
                height: 3,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing12,
                MSXUIConstants.spacing16,
                MSXUIConstants.spacing8,
              ),
              child: Text(
                context.l10n().wallet_select_account,
                style: colors.textFirst.s18W500.copyWith(height: 1.3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: MSXUIConstants.spacing16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final option in options)
                    _AccountRow(
                      option: option,
                      onTap: () => onSelected(option.accountValue),
                    ),
                ],
              ),
            ),
            const SizedBox(height: MSXUIConstants.spacing8),
          ],
        ),
      ),
    );
  }
}

/// 单行账户：左账户名 + 可选灰标签，右对勾。
class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.option,
    required this.onTap,
  });

  final MSXTransferAccountOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing16),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: colors.textFirst.s16W400.copyWith(height: 1.3),
                    ),
                  ),
                  if (option.showNotActivatedTag) ...[
                    const SizedBox(width: MSXUIConstants.spacing6),
                    _NotActivatedTag(),
                  ],
                ],
              ),
            ),
            // Figma check-line：与 ImagesIconAsset.check 路径一致，不用旧粗描边对勾。
            if (option.selected)
              SvgPicture.asset(
                ImagesIconAsset.assetSvgCheck,
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                colorFilter: ColorFilter.mode(
                  colors.textFirst,
                  BlendMode.srcIn,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 灰色功能标签「未开通」：背景 bgGray(#F2F4F6)、文案 textSecond(#87909F)。
class _NotActivatedTag extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Container(
      height: MSXUIConstants.px_16,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing4),
      decoration: BoxDecoration(
        color: colors.bgGray,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
      ),
      child: Text(
        context.l10n().wallet_no_activated,
        style: colors.textSecond.s12W400.copyWith(height: 1.3),
      ),
    );
  }
}
