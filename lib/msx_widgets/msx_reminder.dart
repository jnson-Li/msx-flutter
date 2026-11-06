import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// Reminder 语义风格，对应设计稿 Style
enum MSXReminderStyle {
  /// 卡片底，中性说明
  neutral,

  /// 绿色功能底
  success,

  /// 橙色功能底
  warning,

  /// 红色功能底，标题和正文使用错误色
  error,
}

/// 右侧 ItemIcon，对应设计稿 Prefix Icon + Type
///
/// 设计稿布尔 Prefix Icon 控制的是右侧槽位，不是左侧状态图标。
enum MSXReminderItemIcon {
  /// Prefix Icon=False，不展示右侧图标
  none,

  /// Type=Close，20 热区关闭
  close,

  /// Type=Dropdown，20 热区展开箭头
  dropdown,

  /// 整条提示可点击时使用的导航箭头。
  navigation,
}

/// 由 Style 推导出的颜色与前缀图标，供渲染与单测共用
class MSXReminderVisual {
  const MSXReminderVisual({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.iconColor,
    required this.actionColor,
  });

  final Color background;
  final Color foreground;
  final String icon;
  final Color iconColor;
  final Color actionColor;

  static MSXReminderVisual resolve({
    required MSXColors colors,
    required MSXReminderStyle style,
  }) {
    switch (style) {
      case MSXReminderStyle.success:
        return MSXReminderVisual(
          background: colors.bgGreen,
          foreground: colors.textFirst,
          icon: MSXReminder.successIcon,
          iconColor: colors.textSuccess,
          actionColor: colors.textFirst,
        );
      case MSXReminderStyle.warning:
        return MSXReminderVisual(
          background: colors.bgOrange,
          foreground: colors.textFirst,
          icon: MSXReminder.warningIcon,
          iconColor: colors.textWarning,
          actionColor: colors.textFirst,
        );
      case MSXReminderStyle.error:
        return MSXReminderVisual(
          background: colors.bgRed,
          foreground: colors.textError,
          icon: MSXReminder.errorIcon,
          iconColor: colors.textError,
          actionColor: colors.textFirst,
        );
      case MSXReminderStyle.neutral:
        return MSXReminderVisual(
          background: colors.layerCard,
          foreground: colors.textFirst,
          icon: MSXReminder.infoIcon,
          iconColor: colors.textFirst,
          actionColor: colors.textFirst,
        );
    }
  }
}

/// 设计系统 Reminder 说明提示，还原 Figma MSX Reminder
///
/// 默认宽 350、Style=Neutral、Title/Button=False、右侧 Close。
/// 左侧 16 状态图标由 Style 决定；链接交互留给业务层。
class MSXReminder extends StatefulWidget {
  const MSXReminder({
    super.key,
    this.style = MSXReminderStyle.neutral,
    this.showTitle = false,
    this.showButton = false,
    this.itemIcon = MSXReminderItemIcon.close,
    this.dropdownActive,
    this.title,
    this.message,
    this.buttonText,
    this.onClose,
    this.onButton,
    this.onDropdownChanged,
    this.width = defaultWidth,
  });

  /// 语义风格，改底色和左侧状态图标
  final MSXReminderStyle style;

  /// 14 Medium 标题，对应 Title
  final bool showTitle;

  /// 标题/正文下方 More 文字按钮，对应 Button
  final bool showButton;

  /// 右侧 20 槽位，对应 Prefix Icon + ItemIcon Type
  final MSXReminderItemIcon itemIcon;

  /// Dropdown 受控展开态；为空时由组件内部维护
  final bool? dropdownActive;

  /// 标题文案，空且 [showTitle] 为 true 时按 Style 使用占位
  final String? title;

  /// 正文；为 null 时使用 This is a reminder message.
  final String? message;

  /// More 按钮文案，空时使用 More
  final String? buttonText;

  final VoidCallback? onClose;
  final VoidCallback? onButton;
  final ValueChanged<bool>? onDropdownChanged;

  /// 设计稿固定宽度 350；嵌入页面时可传入 [double.infinity]
  final double width;

  static const defaultWidth = 350.0;

  static const closeButtonKey = Key('msx_reminder_close');
  static const dropdownButtonKey = Key('msx_reminder_dropdown');
  static const moreButtonKey = Key('msx_reminder_more');
  static const leadingIconKey = Key('msx_reminder_leading');
  static const titleKey = Key('msx_reminder_title');
  static const messageKey = Key('msx_reminder_message');

  static const infoIcon = 'assets/images/icon/circle_filled_info.svg';
  static const successIcon = 'assets/images/icon/circle_filled_success.svg';
  static const warningIcon = 'assets/images/icon/circle_filled_warning.svg';
  static const errorIcon = 'assets/images/icon/circle_filled_error.svg';
  static const closeIcon = 'assets/images/icon/close.svg';
  static const chevronDownIcon = 'assets/images/icon/chevron_down.svg';
  static const chevronUpIcon = 'assets/images/icon/chevron_up.svg';
  static const chevronRightIcon = 'assets/images/icon/chevron_right.svg';

  @override
  State<MSXReminder> createState() => _MSXReminderState();
}

class _MSXReminderState extends State<MSXReminder> {
  bool _internalDropdownActive = false;

  bool get _dropdownActive => widget.dropdownActive ?? _internalDropdownActive;

  bool get _hasTitle =>
      widget.showTitle && (widget.title == null || widget.title!.isNotEmpty);

  bool get _hasMessage => widget.message == null || widget.message!.isNotEmpty;

  String get _titleText {
    if (widget.title != null && widget.title!.isNotEmpty) {
      return widget.title!;
    }
    switch (widget.style) {
      case MSXReminderStyle.success:
        return 'Success';
      case MSXReminderStyle.warning:
        return 'Warning';
      case MSXReminderStyle.error:
        return 'Error';
      case MSXReminderStyle.neutral:
        return 'Title';
    }
  }

  String get _messageText => widget.message ?? 'This is a reminder message.';

  @override
  Widget build(BuildContext context) {
    final visual = MSXReminderVisual.resolve(
      colors: context.cvColors(),
      style: widget.style,
    );
    // 说明条：左右 12、上下 8，左侧状态图标 / 文案 / 右侧 ItemIcon 间距 8
    return Container(
      width: widget.width,
      padding: const EdgeInsets.symmetric(
        horizontal: MSXUIConstants.spacing12,
        vertical: MSXUIConstants.spacing8,
      ),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _leadingIcon(visual),
          const SizedBox(width: MSXUIConstants.spacing8),
          Expanded(child: _textBlock(visual)),
          if (widget.itemIcon != MSXReminderItemIcon.none) ...[
            const SizedBox(width: MSXUIConstants.spacing8),
            _itemIcon(visual),
          ],
        ],
      ),
    );
  }

  /// 左侧 16 状态图标放进 20 高容器，和第一行文案对齐
  Widget _leadingIcon(MSXReminderVisual visual) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
      child: SizedBox(
        key: MSXReminder.leadingIconKey,
        width: MSXUIConstants.px_16,
        height: MSXUIConstants.px_16,
        child: _svg(visual.icon, visual.iconColor, MSXUIConstants.px_16),
      ),
    );
  }

  /// 文案列：可选标题、可换行正文，以及 Button=True 时的 More
  Widget _textBlock(MSXReminderVisual visual) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasTitle)
          Text(
            _titleText,
            key: MSXReminder.titleKey,
            style: visual.foreground.s14W500.copyWith(height: 1.3),
          ),
        if (_hasMessage) ...[
          if (_hasTitle) const SizedBox(height: MSXUIConstants.spacing4),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_2),
            child: Text(
              _messageText,
              key: MSXReminder.messageKey,
              style: visual.foreground.s12W400.copyWith(height: 1.3),
            ),
          ),
        ],
        if (widget.showButton) ...[
          const SizedBox(height: MSXUIConstants.spacing8),
          MSXGeneralTextButton(
            key: MSXReminder.moreButtonKey,
            label: widget.buttonText ?? 'More',
            suffixIcon: _svg(
              MSXReminder.chevronRightIcon,
              visual.actionColor,
              MSXUIConstants.px_12,
            ),
            onTap: widget.onButton,
          ),
        ],
      ],
    );
  }

  /// 右侧 ItemIcon：Close 或 Dropdown，图标 16，外槽 20
  Widget _itemIcon(MSXReminderVisual visual) {
    if (widget.itemIcon == MSXReminderItemIcon.navigation) {
      return Padding(
        padding: const EdgeInsets.all(MSXUIConstants.px_2),
        child: _svg(MSXReminder.chevronRightIcon, visual.actionColor,
            MSXUIConstants.px_16),
      );
    }
    final isDropdown = widget.itemIcon == MSXReminderItemIcon.dropdown;
    final path = isDropdown
        ? (_dropdownActive
            ? MSXReminder.chevronUpIcon
            : MSXReminder.chevronDownIcon)
        : MSXReminder.closeIcon;
    return GestureDetector(
      key: isDropdown
          ? MSXReminder.dropdownButtonKey
          : MSXReminder.closeButtonKey,
      behavior: HitTestBehavior.opaque,
      onTap: isDropdown ? _toggleDropdown : widget.onClose,
      child: Padding(
        padding: const EdgeInsets.all(MSXUIConstants.px_2),
        child: _svg(path, visual.actionColor, MSXUIConstants.px_16),
      ),
    );
  }

  void _toggleDropdown() {
    final next = !_dropdownActive;
    if (widget.dropdownActive == null) {
      setState(() => _internalDropdownActive = next);
    }
    widget.onDropdownChanged?.call(next);
  }

  Widget _svg(String path, Color color, double size) {
    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      theme: SvgTheme(currentColor: color),
    );
  }
}
