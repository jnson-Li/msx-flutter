import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 非列表区块的加载中 / 空 / 失败状态占位；内容状态不展示任何东西。
class MSXConsoleStateView extends StatelessWidget {
  const MSXConsoleStateView({super.key, required this.status, this.onRetry});

  final MSXConsoleLoadStatus status;
  final VoidCallback? onRetry;

  static const loadingKey = Key('partner_console_state_loading');
  static const errorKey = Key('partner_console_state_error');
  static const retryKey = Key('partner_console_state_retry');

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    switch (status) {
      case MSXConsoleLoadStatus.loading:
        return const SizedBox(
          key: loadingKey,
          height: 200,
          child: Center(
            child: SizedBox(
              width: MSXUIConstants.px_24,
              height: MSXUIConstants.px_24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      case MSXConsoleLoadStatus.empty:
        return const MSXEmptyDataWidget(top: 80);
      case MSXConsoleLoadStatus.error:
        return Padding(
          key: errorKey,
          padding: const EdgeInsets.symmetric(vertical: 80),
          child: Column(
            children: [
              Text(
                l10n.partner_console_load_failed,
                style: colors.textSecond.s14W400.copyWith(height: 1.3),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: MSXUIConstants.spacing8),
                GestureDetector(
                  key: retryKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: onRetry,
                  child: Text(
                    l10n.auth_retry,
                    style: colors.textFirst.s14W500.copyWith(height: 1.3),
                  ),
                ),
              ],
            ],
          ),
        );
      case MSXConsoleLoadStatus.content:
        return const SizedBox.shrink();
    }
  }
}
