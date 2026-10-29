import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_empty.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

/// 行情列表的空态。断网用网络插画和两行说明，确实没有数据时用「暂无数据」。
class MSXQuoteListPlaceholder extends StatelessWidget {
  const MSXQuoteListPlaceholder({
    super.key,
    required this.failed,
    required this.onRetry,
    this.top = 90,
  });

  /// 请求失败或没有网络。为 false 时表示接口成功但没有条目。
  final bool failed;

  /// 断网空态的重试。没有数据时不展示按钮。
  final VoidCallback onRetry;

  final double top;

  static const networkKey = Key('msx_quote_list_network');
  static const emptyKey = Key('msx_quote_list_empty');

  @override
  Widget build(BuildContext context) {
    if (!failed) {
      return MSXEmptyDataWidget(
        key: emptyKey,
        top: top,
        isCenter: false,
      );
    }
    // 56 网络插画；标题 14 medium 主色，说明 12 regular 次色。
    // 纵列默认会把子组件拉满宽度，重试胶囊必须居中，宽度只包住文案。
    return Padding(
      key: networkKey,
      padding: EdgeInsets.only(top: top),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MSXEmpty(
            type: MSXEmptyType.network,
            size: MSXEmptySize.small,
            showButton: false,
            title: context.l10n().quota_data_load_failed,
            description: context.l10n().quota_check_network_retry,
          ),
          const SizedBox(height: MSXEmptyVisual.contentButtonGap),
          _MSXQuoteRetryButton(
            label: context.l10n().auth_retry,
            onTap: onRetry,
          ),
        ],
      ),
    );
  }
}

/// 断网重试。高 32、左右 12、999 圆角、btn-soft 底、12 medium 主色，宽度只包住文案。
class _MSXQuoteRetryButton extends StatefulWidget {
  const _MSXQuoteRetryButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_MSXQuoteRetryButton> createState() => _MSXQuoteRetryButtonState();
}

class _MSXQuoteRetryButtonState extends State<_MSXQuoteRetryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      key: MSXEmpty.buttonKey,
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      // 不要给容器 alignment。有对齐时它会吃满父级最大宽度，胶囊就会变成整行。
      child: SizedBox(
        height: 32,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _pressed ? colors.btnSoftActive : colors.btnSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              child: Text(
                widget.label,
                maxLines: 1,
                style: colors.textFirst.s12W500.copyWith(height: 1.3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
