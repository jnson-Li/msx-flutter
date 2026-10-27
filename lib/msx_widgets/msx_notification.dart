import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// Notification 语义风格，对应设计稿 Style
enum MSXNotificationStyle {
  /// 通用信息，不表达完成、风险或错误
  neutral,

  /// 成功结果
  success,

  /// 风险或需注意
  warning,

  /// 进行中
  pending,

  /// 失败或错误
  error,
}

/// 页脚按钮组合，对应设计稿 Notification/Button
enum MSXNotificationButtons {
  /// 无按钮
  none,

  /// 一个主按钮
  primary,

  /// 次级 + 主按钮
  primaryAndSecondary,

  /// 两个次级按钮
  secondaryPair,
}

/// 由 Style 推导出的前缀图标，供渲染与单测共用
class MSXNotificationVisual {
  const MSXNotificationVisual({
    required this.icon,
    required this.iconColor,
  });

  final String icon;
  final Color iconColor;

  static MSXNotificationVisual resolve({
    required MSXColors colors,
    required MSXNotificationStyle style,
  }) {
    switch (style) {
      case MSXNotificationStyle.success:
        return MSXNotificationVisual(
          icon: MSXNotification.successIcon,
          iconColor: colors.textSuccess,
        );
      case MSXNotificationStyle.warning:
        return MSXNotificationVisual(
          icon: MSXNotification.warningIcon,
          iconColor: colors.textWarning,
        );
      case MSXNotificationStyle.pending:
        return MSXNotificationVisual(
          icon: MSXNotification.pendingIcon,
          iconColor: colors.textSuccess,
        );
      case MSXNotificationStyle.error:
        return MSXNotificationVisual(
          icon: MSXNotification.errorIcon,
          iconColor: colors.textError,
        );
      case MSXNotificationStyle.neutral:
        return MSXNotificationVisual(
          icon: MSXNotification.infoIcon,
          iconColor: colors.textFirst,
        );
    }
  }
}

/// 设计系统 Notification 通知提醒框，还原 Figma MSX Notification
///
/// 默认宽 350、Style=Neutral、Prefix Icon/Title/Close=True、Button=False。
/// 只定义卡片本身；弹出由 [showMSXNotification] 负责。
class MSXNotification extends StatelessWidget {
  const MSXNotification({
    super.key,
    this.style = MSXNotificationStyle.neutral,
    this.showPrefixIcon = true,
    this.showTitle = true,
    this.showClose = true,
    this.buttons = MSXNotificationButtons.none,
    this.title,
    this.description,
    this.primaryText,
    this.secondaryText,
    this.onPrimary,
    this.onSecondary,
    this.onClose,
    this.width = defaultWidth,
  });

  /// 语义风格，只改前缀图标颜色，不改变卡片底色
  final MSXNotificationStyle style;

  /// 左侧 16 状态图标，对应 Prefix Icon
  final bool showPrefixIcon;

  /// 14 Medium 标题，对应 Title
  final bool showTitle;

  /// 右上角 16 关闭，对应 Close
  final bool showClose;

  /// 底部 24 按钮组合，对应 Button
  final MSXNotificationButtons buttons;

  /// 标题文案，空且 [showTitle] 为 true 时使用 Title
  final String? title;

  /// 描述文案，空时使用 This is a description message
  final String? description;

  /// 主按钮文案，空时使用 Button
  final String? primaryText;

  /// 次级按钮文案，空时使用 Button
  final String? secondaryText;

  final VoidCallback? onPrimary;
  final VoidCallback? onSecondary;
  final VoidCallback? onClose;

  /// 设计稿固定宽度 350
  final double width;

  static const defaultWidth = 350.0;

  static const closeButtonKey = Key('msx_notification_close');
  static const prefixIconKey = Key('msx_notification_prefix');
  static const primaryButtonKey = Key('msx_notification_primary');
  static const secondaryButtonKey = Key('msx_notification_secondary');
  static const titleKey = Key('msx_notification_title');
  static const descriptionKey = Key('msx_notification_description');

  static const closeIcon = 'assets/images/icon/close.svg';
  static const infoIcon = 'assets/images/icon/circle_filled_info.svg';
  static const successIcon = 'assets/images/icon/circle_filled_success.svg';
  static const warningIcon = 'assets/images/icon/circle_filled_warning.svg';
  static const errorIcon = 'assets/images/icon/circle_filled_error.svg';
  static const pendingIcon = 'assets/images/icon/circle_filled_progress.svg';

  bool get _hasTitle => showTitle && (title == null || title!.isNotEmpty);

  bool get _hasButtons => buttons != MSXNotificationButtons.none;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXNotificationVisual.resolve(colors: colors, style: style);
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing12,
        MSXUIConstants.spacing16,
        MSXUIConstants.spacing12,
      ),
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
        boxShadow: [
          BoxShadow(
            color: colors.bgShadow,
            offset: const Offset(0, 4),
            blurRadius: MSXUIConstants.px_14,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _contentRow(colors, visual),
          if (_hasButtons) ...[
            const SizedBox(height: MSXUIConstants.spacing12),
            _buttonRow(),
          ],
        ],
      ),
    );
  }

  /// 内容行：可选前缀图标、标题/描述、关闭
  Widget _contentRow(MSXColors colors, MSXNotificationVisual visual) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showPrefixIcon) ...[
          Padding(
            padding:
                const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing2),
            child: SizedBox(
              key: prefixIconKey,
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_16,
              child: SvgPicture.asset(
                visual.icon,
                width: MSXUIConstants.px_16,
                height: MSXUIConstants.px_16,
                theme: SvgTheme(currentColor: visual.iconColor),
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
        ],
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _textBlock(colors)),
              if (showClose) ...[
                const SizedBox(width: MSXUIConstants.spacing8),
                _closeButton(colors),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _textBlock(MSXColors colors) {
    final titleText = title ?? 'Title';
    final descriptionText = description ?? 'This is a description message';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasTitle)
          Text(
            titleText,
            key: titleKey,
            style: colors.textFirst.s14W500.copyWith(height: 1.3),
          ),
        if (_hasTitle) const SizedBox(height: MSXUIConstants.spacing4),
        Text(
          descriptionText,
          key: descriptionKey,
          style: colors.textFirst.s14W400.copyWith(height: 1.3),
        ),
      ],
    );
  }

  Widget _closeButton(MSXColors colors) {
    return GestureDetector(
      key: closeButtonKey,
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing2),
        child: SizedBox(
          width: MSXUIConstants.px_16,
          height: MSXUIConstants.px_16,
          child: SvgPicture.asset(
            closeIcon,
            width: MSXUIConstants.px_16,
            height: MSXUIConstants.px_16,
            theme: SvgTheme(currentColor: colors.textFirst),
          ),
        ),
      ),
    );
  }

  /// 底部按钮右对齐，高 24，间距 12
  Widget _buttonRow() {
    final primary = KeyedSubtree(
      key: primaryButtonKey,
      child: MSXGeneralButton(
        label: primaryText ?? 'Button',
        size: MSXGeneralButtonSize.s24,
        style: buttons == MSXNotificationButtons.secondaryPair
            ? MSXGeneralButtonStyle.secondary
            : MSXGeneralButtonStyle.primary,
        onTap: onPrimary,
      ),
    );
    final secondary = KeyedSubtree(
      key: secondaryButtonKey,
      child: MSXGeneralButton(
        label: secondaryText ?? 'Button',
        size: MSXGeneralButtonSize.s24,
        style: MSXGeneralButtonStyle.secondary,
        onTap: onSecondary,
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (buttons == MSXNotificationButtons.primaryAndSecondary ||
            buttons == MSXNotificationButtons.secondaryPair) ...[
          secondary,
          const SizedBox(width: MSXUIConstants.spacing12),
        ],
        if (buttons != MSXNotificationButtons.none) primary,
      ],
    );
  }
}

/// 在页面顶部弹出 Notification，关闭后移除 Overlay
OverlayEntry showMSXNotification(
  BuildContext context, {
  MSXNotificationStyle style = MSXNotificationStyle.neutral,
  bool showPrefixIcon = true,
  bool showTitle = true,
  bool showClose = true,
  MSXNotificationButtons buttons = MSXNotificationButtons.none,
  String? title,
  String? description,
  String? primaryText,
  String? secondaryText,
  VoidCallback? onPrimary,
  VoidCallback? onSecondary,
  VoidCallback? onClose,
}) {
  late OverlayEntry entry;
  void dismiss() {
    if (entry.mounted) {
      entry.remove();
    }
  }

  entry = OverlayEntry(
    builder: (overlayContext) {
      return SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: MSXUIConstants.spacing12),
            child: Material(
              type: MaterialType.transparency,
              child: MSXNotification(
                style: style,
                showPrefixIcon: showPrefixIcon,
                showTitle: showTitle,
                showClose: showClose,
                buttons: buttons,
                title: title,
                description: description,
                primaryText: primaryText,
                secondaryText: secondaryText,
                onPrimary: () {
                  onPrimary?.call();
                },
                onSecondary: () {
                  onSecondary?.call();
                },
                onClose: () {
                  dismiss();
                  onClose?.call();
                },
              ),
            ),
          ),
        ),
      );
    },
  );
  Overlay.of(context).insert(entry);
  return entry;
}
