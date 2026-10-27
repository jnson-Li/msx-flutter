import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Toast 语义状态，对应设计稿 Status
enum MSXToastStatus {
  /// 通用信息，无前缀图标
  info,

  /// 成功反馈
  success,

  /// 风险或需注意
  warning,

  /// 失败或错误
  error,
}

/// 由 Status 推导出的图标，供渲染与单测共用
class MSXToastVisual {
  const MSXToastVisual({
    required this.showIcon,
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.textColor,
  });

  final bool showIcon;
  final String? icon;
  final Color iconColor;
  final Color background;
  final Color textColor;

  static MSXToastVisual resolve({
    required MSXColors colors,
    required MSXToastStatus status,
  }) {
    switch (status) {
      case MSXToastStatus.success:
        return MSXToastVisual(
          showIcon: true,
          icon: MSXToast.successIcon,
          iconColor: colors.white,
          background: MSXJCBaseColor.gray14,
          textColor: colors.white,
        );
      case MSXToastStatus.warning:
        return MSXToastVisual(
          showIcon: true,
          icon: MSXToast.warningIcon,
          iconColor: colors.white,
          background: MSXJCBaseColor.gray14,
          textColor: colors.white,
        );
      case MSXToastStatus.error:
        return MSXToastVisual(
          showIcon: true,
          icon: MSXToast.errorIcon,
          iconColor: colors.white,
          background: MSXJCBaseColor.gray14,
          textColor: colors.white,
        );
      case MSXToastStatus.info:
        return MSXToastVisual(
          showIcon: false,
          icon: null,
          iconColor: colors.white,
          background: MSXJCBaseColor.gray14,
          textColor: colors.white,
        );
    }
  }
}

/// 设计系统 Toast 轻提示，还原 Figma MSX Toast
///
/// 默认 Status=Info。宽度随内容 Hug，最大为屏宽 60%。
/// 只定义卡片本身；弹出、时长和位置由 [showMSXToast] 或业务层负责。
class MSXToast extends StatelessWidget {
  const MSXToast({
    super.key,
    this.status = MSXToastStatus.info,
    this.message,
    this.maxWidth,
  });

  /// 信息语义，只改前缀图标，不改变底色
  final MSXToastStatus status;

  /// 14 Regular 文案；空时按 Status 使用占位
  final String? message;

  /// 最大宽度；空时使用屏宽 60%
  final double? maxWidth;

  static const iconKey = Key('msx_toast_icon');
  static const messageKey = Key('msx_toast_message');

  static const successIcon = 'assets/images/icon/circle_filled_success.svg';
  static const warningIcon = 'assets/images/icon/circle_filled_warning.svg';
  static const errorIcon = 'assets/images/icon/circle_filled_error.svg';

  static const defaultInfoMessage = 'This is a info toast';
  static const defaultSuccessMessage = 'This is a success toast';
  static const defaultWarningMessage = 'This is a warning toast';
  static const defaultErrorMessage = 'This is an error toast';

  String get _messageText {
    if (message != null && message!.isNotEmpty) {
      return message!;
    }
    switch (status) {
      case MSXToastStatus.success:
        return defaultSuccessMessage;
      case MSXToastStatus.warning:
        return defaultWarningMessage;
      case MSXToastStatus.error:
        return defaultErrorMessage;
      case MSXToastStatus.info:
        return defaultInfoMessage;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXToastVisual.resolve(colors: colors, status: status);
    final limit = maxWidth ?? MediaQuery.sizeOf(context).width * 0.6;
    // 胶囊条：左右 16、上下 8、圆角 8；有图标时间距 8，图标 16 放在 21 高槽位
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: limit),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.spacing16,
            vertical: MSXUIConstants.spacing8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (visual.showIcon && visual.icon != null) ...[
                SizedBox(
                  key: iconKey,
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_21,
                  child: Center(
                    child: SvgPicture.asset(
                      visual.icon!,
                      width: MSXUIConstants.px_16,
                      height: MSXUIConstants.px_16,
                      fit: BoxFit.contain,
                      theme: SvgTheme(currentColor: visual.iconColor),
                    ),
                  ),
                ),
                const SizedBox(width: MSXUIConstants.spacing8),
              ],
              Flexible(
                child: Text(
                  _messageText,
                  key: messageKey,
                  style: visual.textColor.s14W400.copyWith(height: 1.3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

OverlayEntry? _currentToastEntry;
Timer? _currentToastTimer;

void _removeToastEntry(OverlayEntry? entry) {
  _currentToastTimer?.cancel();
  _currentToastTimer = null;
  if (entry != null && entry.mounted) {
    entry.remove();
  }
  if (identical(_currentToastEntry, entry)) {
    _currentToastEntry = null;
  }
}

/// 在页面正中弹出 Toast；同时只保留一条。[duration] 为空时不自动消失
OverlayEntry showMSXToast(
  BuildContext context, {
  MSXToastStatus status = MSXToastStatus.info,
  String? message,
  Duration? duration = const Duration(seconds: 2),
}) {
  // 先安全摘掉旧条，避免重复 remove 已卸载的 OverlayEntry
  _removeToastEntry(_currentToastEntry);

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) {
      return SafeArea(
        child: Align(
          alignment: Alignment.center,
          child: Material(
            type: MaterialType.transparency,
            child: MSXToast(
              status: status,
              message: message,
            ),
          ),
        ),
      );
    },
  );
  _currentToastEntry = entry;
  Overlay.of(context).insert(entry);
  if (duration != null) {
    _currentToastTimer = Timer(duration, () {
      if (identical(_currentToastEntry, entry)) {
        _removeToastEntry(entry);
      }
    });
  }
  return entry;
}

/// 移除当前 Toast，已消失时不会重复 remove
void hideMSXToast() {
  _removeToastEntry(_currentToastEntry);
}
