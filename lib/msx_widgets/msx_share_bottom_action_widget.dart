import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 分享动作类型预设
enum MSXShareActionType {
  telegram,
  x,
  copy,
  save,
  more,
  custom,
}

/// 分享底栏单个动作配置项
class MSXShareActionItem {
  const MSXShareActionItem({
    required this.type,
    required this.onTap,
    this.title,
    this.icon,
    this.key,
    this.enabled = true,
  });

  /// 动作类型
  final MSXShareActionType type;

  /// 点击回调
  final VoidCallback onTap;

  /// 自定义标题（为空时根据 [type] 读取默认国际化文案）
  final String? title;

  /// 自定义 SVG 图标资产路径（为空时根据 [type] 读取默认图标）
  final String? icon;

  /// 对应组件的 Key，便于单测和自动化测试定位
  final Key? key;

  /// 是否可用；禁用时不可点击且样式置灰
  final bool enabled;

  // ---------------- 常用预设快捷工厂构造 ----------------

  factory MSXShareActionItem.telegram({
    required VoidCallback onTap,
    String? title,
    String? icon,
    Key? key,
    bool enabled = true,
  }) {
    return MSXShareActionItem(
      type: MSXShareActionType.telegram,
      onTap: onTap,
      title: title,
      icon: icon,
      key: key ?? const Key('msx_share_action_telegram'),
      enabled: enabled,
    );
  }

  factory MSXShareActionItem.x({
    required VoidCallback onTap,
    String? title,
    String? icon,
    Key? key,
    bool enabled = true,
  }) {
    return MSXShareActionItem(
      type: MSXShareActionType.x,
      onTap: onTap,
      title: title,
      icon: icon,
      key: key ?? const Key('msx_share_action_x'),
      enabled: enabled,
    );
  }

  factory MSXShareActionItem.copy({
    required VoidCallback onTap,
    String? title,
    String? icon,
    Key? key,
    bool enabled = true,
  }) {
    return MSXShareActionItem(
      type: MSXShareActionType.copy,
      onTap: onTap,
      title: title,
      icon: icon,
      key: key ?? const Key('msx_share_action_copy'),
      enabled: enabled,
    );
  }

  factory MSXShareActionItem.save({
    required VoidCallback onTap,
    String? title,
    String? icon,
    Key? key,
    bool enabled = true,
  }) {
    return MSXShareActionItem(
      type: MSXShareActionType.save,
      onTap: onTap,
      title: title,
      icon: icon,
      key: key ?? const Key('msx_share_action_save'),
      enabled: enabled,
    );
  }

  /// 常用预设：更多（调起系统/原生分享）
  factory MSXShareActionItem.more({
    required VoidCallback onTap,
    String? title,
    String? icon,
    Key? key,
    bool enabled = true,
  }) {
    return MSXShareActionItem(
      type: MSXShareActionType.more,
      onTap: onTap,
      title: title,
      icon: icon,
      key: key ?? const Key('msx_share_action_more'),
      enabled: enabled,
    );
  }

  factory MSXShareActionItem.custom({
    required VoidCallback onTap,
    required String title,
    required String icon,
    Key? key,
    bool enabled = true,
  }) {
    return MSXShareActionItem(
      type: MSXShareActionType.custom,
      onTap: onTap,
      title: title,
      icon: icon,
      key: key ?? const Key('msx_share_action_custom'),
      enabled: enabled,
    );
  }

  /// 获取动作展示标题
  String resolveTitle(BuildContext context) {
    if (title != null && title!.isNotEmpty) {
      return title!;
    }
    switch (type) {
      case MSXShareActionType.telegram:
        return 'Telegram';
      case MSXShareActionType.x:
        return 'X';
      case MSXShareActionType.copy:
        return context.l10n().jc_copy;
      case MSXShareActionType.save:
        return context.l10n().download;
      case MSXShareActionType.more:
        return context.l10n().more;
      case MSXShareActionType.custom:
        return '';
    }
  }

  /// 获取动作展示 SVG 图标路径
  String resolveIcon() {
    if (icon != null && icon!.isNotEmpty) {
      return icon!;
    }
    switch (type) {
      case MSXShareActionType.telegram:
        return MsximageAsset.assetSvgMsxIconsShareTgIcon;
      case MSXShareActionType.x:
        return MsximageAsset.assetSvgMsxIconsShareXIcon;
      case MSXShareActionType.copy:
        return MsximageAsset.assetSvgMsxOnCopy;
      case MSXShareActionType.save:
        return MsximageAsset.assetSvgMsxIconsShareDownloadIcon;
      case MSXShareActionType.more:
        return MsximageAsset.assetSvgMsxIconsShareMoreIcon;
      case MSXShareActionType.custom:
        return '';
    }
  }

  /// 获取动作项 Key
  Key resolveKey() {
    if (key != null) {
      return key!;
    }
    switch (type) {
      case MSXShareActionType.telegram:
        return const Key('msx_share_action_telegram');
      case MSXShareActionType.x:
        return const Key('msx_share_action_x');
      case MSXShareActionType.copy:
        return const Key('msx_share_action_copy');
      case MSXShareActionType.save:
        return const Key('msx_share_action_save');
      case MSXShareActionType.more:
        return const Key('msx_share_action_more');
      case MSXShareActionType.custom:
        return const Key('msx_share_action_custom');
    }
  }
}

/// 通用底部分享动作栏组件
///
/// 支持调用方通过 [actions] 自由配置要展示哪些动作按钮、文案与顺序。
class MSXShareBottomActionWidget extends StatelessWidget {
  const MSXShareBottomActionWidget({
    super.key,
    required this.actions,
    this.padding = const EdgeInsets.only(top: 16, bottom: 34),
    this.scrollable = false,
  });

  /// 动作项列表
  final List<MSXShareActionItem> actions;

  /// 外层边距
  final EdgeInsetsGeometry padding;

  /// 是否横向滚动展示（多于 4 项时建议开启）
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    final Widget content;
    if (scrollable) {
      content = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              SizedBox(
                width: 72,
                child: _buildActionItem(context, actions[i]),
              ),
            ],
          ],
        ),
      );
    } else {
      content = Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final action in actions)
            Expanded(
              child: _buildActionItem(context, action),
            ),
        ],
      );
    }

    return Container(
      padding: padding,
      child: content,
    );
  }

  /// 单个操作项组件
  Widget _buildActionItem(BuildContext context, MSXShareActionItem action) {
    final colors = context.cvColors();
    final isEnabled = action.enabled;
    final title = action.resolveTitle(context);
    final icon = action.resolveIcon();
    final itemKey = action.resolveKey();

    final Color bgColor =
        isEnabled ? colors.bgSecond : colors.bgSecond.withValues(alpha: 0.5);
    final Color iconColor =
        isEnabled ? colors.textFirst : colors.textDisable;
    final TextStyle textStyle = isEnabled
        ? colors.textSecond.s12W400
        : colors.textDisable.s12W400;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: title,
      child: InkWell(
        key: itemKey,
        onTap: isEnabled ? action.onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 圆形背景 + 图标
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: icon.isNotEmpty
                    ? SvgPicture.asset(
                        icon,
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          iconColor,
                          BlendMode.srcIn,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 10),
              // 底部文案
              Text(
                title,
                style: textStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 海报卡片底部信息栏组件：左侧展示邀请码及扫码提示，右侧展示白底二维码
class MSXSharePosterBottomWidget extends StatelessWidget {
  const MSXSharePosterBottomWidget({
    super.key,
    required this.qrData,
    this.inviteCode,
    this.hintText,
    this.richHint,
    this.hintWidget,
    this.codeLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    this.borderRadius = const BorderRadius.only(
      bottomLeft: Radius.circular(16),
      bottomRight: Radius.circular(16),
    ),
    this.backgroundColor = Colors.white,
    this.qrSize = 60,
    this.qrKey,
  });

  /// 二维码链接数据
  final String qrData;

  /// 邀请码（若为空则显示空字符或仅展示标签）
  final String? inviteCode;

  /// 扫码提示文案（默认使用 context.l10n().share_invitation_code_img_hint）
  final String? hintText;

  /// 富文本提示文案（优先于 [hintText]）
  final InlineSpan? richHint;

  /// 自定义提示组件（最高优先级）
  final Widget? hintWidget;

  /// 自定义邀请码标题（默认使用 context.l10n().jc_invitation_code）
  final String? codeLabel;

  /// 容器内边距，默认四周 16
  final EdgeInsetsGeometry padding;

  /// 底部圆角，默认底部左右 16 圆角
  final BorderRadiusGeometry? borderRadius;

  /// 背景颜色，默认白色
  final Color backgroundColor;

  /// 二维码尺寸，默认 60×60
  final double qrSize;

  /// QrImageView 的 Key
  final Key? qrKey;

  @override
  Widget build(BuildContext context) {
    final effectiveLabel = codeLabel ?? context.l10n().jc_invitation_code;
    final effectiveHint =
        hintText ?? context.l10n().share_invitation_code_img_hint;
    final effectiveCode = inviteCode ?? '';

    final Widget hintChild;
    if (hintWidget != null) {
      hintChild = hintWidget!;
    } else if (richHint != null) {
      hintChild = Text.rich(
        richHint!,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    } else {
      hintChild = Text(
        effectiveHint,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color(0xFF87909F),
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.3,
        ),
      );
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: backgroundColor,
      ),
      child: Row(
        children: [
          // 左侧：小 logo 图标 + 品牌名 + 副文字
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$effectiveLabel: $effectiveCode',
                  style: context.cvColors().black.s14W700,
                ),
                const SizedBox(height: 5),
                // 扫码提示文字（使用已有多语言 key 或富文本/自定义组件）
                hintChild,
              ],
            ),
          ),
          // 右侧：白底二维码
          Container(
            margin: const EdgeInsets.only(left: 12),
            width: qrSize,
            height: qrSize,
            child: QrImageView(
              key: qrKey ?? ValueKey<String>(qrData),
              data: qrData,
              padding: const EdgeInsets.all(4),
              backgroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
