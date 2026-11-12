import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_empty.dart';

/// 麦点通用状态视图：加载失败（带重试）与空数据两种形态
class MSXNewsPointStateView extends StatelessWidget {
  final String message;
  final String? title;
  final String? iconAsset;
  final IconData? icon;
  final String? buttonLabel;
  final double iconSize;

  /// 为空时不展示重试按钮（空数据态）
  final VoidCallback? onRetry;

  static const iconKey = Key('msx_news_point_state_icon');
  static const titleKey = Key('msx_news_point_state_title');
  static const messageKey = Key('msx_news_point_state_message');
  static const buttonKey = Key('msx_news_point_state_button');

  static const networkAsset = 'assets/images/empty/network.svg';
  static const emptyAsset = 'assets/images/empty/order.svg';

  const MSXNewsPointStateView({
    super.key,
    required this.message,
    this.title,
    this.iconAsset,
    this.icon,
    this.buttonLabel,
    this.iconSize = 56,
    this.onRetry,
  });

  /// 加载失败态（网络错误）
  factory MSXNewsPointStateView.error(
    BuildContext context, {
    required VoidCallback onRetry,
    String? title,
    String? message,
    String? buttonLabel,
  }) {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    return MSXNewsPointStateView(
      title: title ?? context.l10n().quota_data_load_failed,
      message: message ?? context.l10n().quota_check_network_retry,
      iconAsset: networkAsset,
      iconSize: 56,
      buttonLabel: buttonLabel ?? (isZh ? '刷新' : context.l10n().reload_again),
      onRetry: onRetry,
    );
  }

  /// 空数据态
  factory MSXNewsPointStateView.empty(
    BuildContext context, {
    String? message,
    String? title,
  }) {
    return MSXNewsPointStateView(
      title: title,
      message: message ?? context.l10n().no_data,
      iconAsset: emptyAsset,
      iconSize: 80,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final retry = onRetry;
    final hasTitle = title != null && title!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildIcon(colors),
          if (hasTitle) ...[
            const SizedBox(height: 16),
            Text(
              title!,
              key: titleKey,
              textAlign: TextAlign.center,
              style: colors.textFirst.s16W500.copyWith(height: 1.3),
            ),
          ],
          SizedBox(height: hasTitle ? 8 : 16),
          Text(
            message,
            key: messageKey,
            textAlign: TextAlign.center,
            style: colors.textSecond.s14W400.copyWith(height: 1.3),
          ),
          if (retry != null) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KeyedSubtree(
                  key: buttonKey,
                  child: MSXGeneralButton(
                    label: buttonLabel ?? context.l10n().reload_again,
                    style: MSXGeneralButtonStyle.secondary,
                    size: MSXGeneralButtonSize.s32,
                    onTap: retry,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIcon(MSXColors colors) {
    if (iconAsset != null) {
      return SizedBox(
        key: iconKey,
        width: iconSize,
        height: iconSize,
        child: SvgPicture.asset(
          iconAsset!,
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
          colorMapper: MSXEmptyColorMapper(
            ink: colors.textFirst,
            paper: colors.bgFirst,
            mark: colors.layerCard,
            brand: colors.primary,
          ),
        ),
      );
    }
    return Icon(
      icon ?? Icons.inbox_outlined,
      key: iconKey,
      size: iconSize,
      color: colors.textThird,
    );
  }
}
