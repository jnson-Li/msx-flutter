import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Result 使用场景，对应设计稿 Type / Popup
enum MSXResultType {
  /// 整页结果，图标 72，标题 18，描述 14，左右 32
  page,

  /// 弹层结果，图标 56，标题 16，描述 12，左右 16
  popup,
}

/// Result 状态，对应设计稿 State
enum MSXResultStatus {
  /// 成功
  success,

  /// 失败
  failed,

  /// 进行中，使用时钟图标
  ongoing,
}

/// 由 Type / Status 推导出的尺寸和图标，供渲染与单测共用
class MSXResultVisual {
  const MSXResultVisual({
    required this.icon,
    required this.iconSize,
    required this.horizontalPadding,
    required this.titleSize,
    required this.subtitleSize,
  });

  final String icon;
  final double iconSize;
  final double horizontalPadding;
  final double titleSize;
  final double subtitleSize;

  static MSXResultVisual resolve({
    required MSXResultType type,
    required MSXResultStatus status,
  }) {
    final isPopup = type == MSXResultType.popup;
    // 状态只换图标路径；尺寸和字号由 Page / Popup 决定
    final String icon;
    switch (status) {
      case MSXResultStatus.success:
        icon = MSXResult.successIcon;
        break;
      case MSXResultStatus.failed:
        icon = MSXResult.errorIcon;
        break;
      case MSXResultStatus.ongoing:
        icon = MSXResult.pendingIcon;
        break;
    }
    return MSXResultVisual(
      icon: icon,
      iconSize: isPopup ? MSXUIConstants.px_56 : MSXUIConstants.px_72,
      horizontalPadding:
          isPopup ? MSXUIConstants.spacing16 : MSXUIConstants.spacing32,
      titleSize:
          isPopup ? MSXUIConstants.textSize16 : MSXUIConstants.textSize18,
      subtitleSize:
          isPopup ? MSXUIConstants.textSize12 : MSXUIConstants.textSize14,
    );
  }
}

/// 设计系统 Result 结果页内容区，还原 Figma MSX Result
///
/// 默认 Type=Page、State=Success、Title/Subtitle=True。
/// 只包含状态图标和文案；导航栏与页脚按钮由页面或 Modal 组合。
class MSXResult extends StatelessWidget {
  const MSXResult({
    super.key,
    this.type = MSXResultType.page,
    this.status = MSXResultStatus.success,
    this.showTitle = true,
    this.showSubtitle = true,
    this.title,
    this.subtitle,
  });

  /// Page 或 Popup，改图标和字号
  final MSXResultType type;

  /// Success / Failed / Ongoing
  final MSXResultStatus status;

  /// 标题，对应 Title
  final bool showTitle;

  /// 描述，对应 Subtitle
  final bool showSubtitle;

  /// 标题文案，空且 [showTitle] 为 true 时按 Status 使用占位
  final String? title;

  /// 描述文案，空且 [showSubtitle] 为 true 时使用设计占位
  final String? subtitle;

  static const iconKey = Key('msx_result_icon');
  static const titleKey = Key('msx_result_title');
  static const subtitleKey = Key('msx_result_subtitle');

  static const successIcon = 'assets/images/status/success.svg';
  static const errorIcon = 'assets/images/status/error.svg';
  static const pendingIcon = 'assets/images/status/pending.svg';

  static const defaultSubtitle =
      'This is a description This is a description This is a description This is a description';

  bool get _hasTitle => showTitle && (title == null || title!.isNotEmpty);

  bool get _hasSubtitle =>
      showSubtitle && (subtitle == null || subtitle!.isNotEmpty);

  String get _titleText {
    if (title != null && title!.isNotEmpty) {
      return title!;
    }
    switch (status) {
      case MSXResultStatus.success:
        return 'Success Text';
      case MSXResultStatus.failed:
        return 'Failed Text';
      case MSXResultStatus.ongoing:
        return 'Ongoing Text';
    }
  }

  String get _subtitleText => subtitle ?? defaultSubtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXResultVisual.resolve(type: type, status: status);
    // 结果内容：左右按 Type 留白，图标与文案间距 16，标题与描述间距 8
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: visual.horizontalPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            key: iconKey,
            width: visual.iconSize,
            height: visual.iconSize,
            child: SvgPicture.asset(
              visual.icon,
              width: visual.iconSize,
              height: visual.iconSize,
              fit: BoxFit.contain,
            ),
          ),
          if (_hasTitle || _hasSubtitle) ...[
            const SizedBox(height: MSXUIConstants.spacing16),
            _textBlock(colors, visual),
          ],
        ],
      ),
    );
  }

  /// 居中标题和描述，长文案换行增高，不截断
  Widget _textBlock(MSXColors colors, MSXResultVisual visual) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_hasTitle)
          Text(
            _titleText,
            key: titleKey,
            textAlign: TextAlign.center,
            style: colors.textFirst.s18W500.copyWith(
              fontSize: visual.titleSize,
              height: 1.3,
            ),
          ),
        if (_hasSubtitle) ...[
          if (_hasTitle) const SizedBox(height: MSXUIConstants.spacing8),
          Text(
            _subtitleText,
            key: subtitleKey,
            textAlign: TextAlign.center,
            style: colors.textSecond.s14W400.copyWith(
              fontSize: visual.subtitleSize,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}
