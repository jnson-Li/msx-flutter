import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Avatar 尺寸，对应设计稿 Size
enum MSXAvatarSize {
  /// 16px，列表极小标识
  size16,

  /// 20px
  size20,

  /// 24px
  size24,

  /// 28px，导航栏独立使用
  size28,

  /// 32px
  size32,

  /// 36px，默认样式
  size36,

  /// 48px
  size48,

  /// 56px，可叠加 Edit
  size56,

  /// 64px，可叠加 Edit
  size64,
}

/// 由 Size / Edit 推导出的几何，供渲染与单测共用
class MSXAvatarVisual {
  const MSXAvatarVisual({
    required this.size,
    required this.diamondSize,
    required this.diamondRadius,
    required this.diamondLeft,
    required this.diamondTop,
    required this.diamondBox,
    required this.showEdit,
  });

  /// 圆形头像边长
  final double size;

  /// 旋转前菱形边长
  final double diamondSize;

  /// 菱形圆角
  final double diamondRadius;

  /// 菱形容器相对头像左上角的偏移
  final double diamondLeft;
  final double diamondTop;

  /// 旋转后菱形外包盒，等于 diamondSize * √2
  final double diamondBox;

  /// 仅 56 / 64 且 Edit=True 时展示编辑角标
  final bool showEdit;

  static MSXAvatarVisual resolve({
    required MSXAvatarSize size,
    required bool edit,
  }) {
    switch (size) {
      case MSXAvatarSize.size16:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_16,
          diamondSize: 5.2,
          diamondRadius: 1.2,
          diamondLeft: 4.4,
          diamondTop: 3.6,
          diamondBox: 7.354,
          showEdit: false,
        );
      case MSXAvatarSize.size20:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_20,
          diamondSize: 6.5,
          diamondRadius: MSXUIConstants.radius2,
          diamondLeft: 5.5,
          diamondTop: 4.5,
          diamondBox: 9.192,
          showEdit: false,
        );
      case MSXAvatarSize.size24:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_24,
          diamondSize: 7.8,
          diamondRadius: MSXUIConstants.radius2,
          diamondLeft: 6.6,
          diamondTop: 5.4,
          diamondBox: 11.031,
          showEdit: false,
        );
      case MSXAvatarSize.size28:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_28,
          diamondSize: 9.1,
          diamondRadius: MSXUIConstants.radius2,
          diamondLeft: 7.7,
          diamondTop: 6.3,
          diamondBox: 12.869,
          showEdit: false,
        );
      case MSXAvatarSize.size32:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_32,
          diamondSize: 10.4,
          diamondRadius: MSXUIConstants.radius2,
          diamondLeft: 8.8,
          diamondTop: 7.2,
          diamondBox: 14.708,
          showEdit: false,
        );
      case MSXAvatarSize.size36:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_36,
          diamondSize: 11.7,
          diamondRadius: MSXUIConstants.radius4,
          diamondLeft: 9.9,
          diamondTop: 8.1,
          diamondBox: 16.546,
          showEdit: false,
        );
      case MSXAvatarSize.size48:
        return const MSXAvatarVisual(
          size: MSXUIConstants.px_48,
          diamondSize: 15.6,
          diamondRadius: MSXUIConstants.radius4,
          diamondLeft: 13.2,
          diamondTop: 10.8,
          diamondBox: 22.062,
          showEdit: false,
        );
      case MSXAvatarSize.size56:
        return MSXAvatarVisual(
          size: MSXUIConstants.px_56,
          diamondSize: 18.2,
          diamondRadius: MSXUIConstants.radius6,
          diamondLeft: 15.4,
          diamondTop: 12.6,
          diamondBox: 25.739,
          showEdit: edit,
        );
      case MSXAvatarSize.size64:
        return MSXAvatarVisual(
          size: MSXUIConstants.px_64,
          diamondSize: 20.8,
          diamondRadius: MSXUIConstants.radius6,
          diamondLeft: 17.6,
          diamondTop: 14.4,
          diamondBox: 29.416,
          showEdit: edit,
        );
    }
  }
}

/// 设计系统 Avatar 头像，还原 Figma MSX Avatar
///
/// 默认 Size=36、Edit=False。无图片时使用卡片底 + 山形遮罩 + 品牌菱形；
/// 有 [imageUrl] 时替换为圆形裁剪图。Edit 仅在 56 / 64 展示 24 编辑角标。
/// 点击热区为整颗头像。
class MSXAvatar extends StatelessWidget {
  const MSXAvatar({
    super.key,
    this.size = MSXAvatarSize.size36,
    this.edit = false,
    this.imageUrl,
    this.onTap,
  });

  /// 对应设计稿 Size
  final MSXAvatarSize size;

  /// 对应设计稿 Edit，仅 56 / 64 生效
  final bool edit;

  /// 实际头像地址；空则使用默认插画
  final String? imageUrl;

  /// 整颗头像热区，对应交互规范「点击热区」
  final VoidCallback? onTap;

  static const rootKey = Key('msx_avatar');
  static const defaultKey = Key('msx_avatar_default');
  static const imageKey = Key('msx_avatar_image');
  static const diamondKey = Key('msx_avatar_diamond');
  static const editKey = Key('msx_avatar_edit');

  static const defaultMask = 'assets/msxImage/msx_user_head_unlogin.svg';
  static const editIcon = 'assets/msxImage/msx_avatar_edit.svg';

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXAvatarVisual.resolve(size: size, edit: edit);
    final content = hasImage
        ? _buildNetworkAvatar(context, visual, colors)
        : _buildDefaultIllustration(context, visual, colors);

    // 圆形内容 + 可选 Edit 角标：角标贴右下，不裁出 24 盒
    Widget avatar = Stack(
      clipBehavior: Clip.none,
      children: [
        content,
        if (visual.showEdit)
          Positioned(
            right: 0,
            bottom: 0,
            width: MSXUIConstants.px_24,
            height: MSXUIConstants.px_24,
            child: SvgPicture.asset(
              context.assetNoDark(editIcon),
              key: editKey,
              width: MSXUIConstants.px_24,
              height: MSXUIConstants.px_24,
              fit: BoxFit.contain,
            ),
          ),
      ],
    );

    if (onTap != null) {
      avatar = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: avatar,
      );
    }

    return SizedBox(
      key: rootKey,
      width: visual.size,
      height: visual.size,
      child: avatar,
    );
  }

  /// 默认插画：卡片底圆 + 山形遮罩 + 45° 品牌菱形
  Widget _buildDefaultIllustration(
    BuildContext context,
    MSXAvatarVisual visual,
    MSXColors colors,
  ) {
    return SizedBox(
      key: defaultKey,
      width: visual.size,
      height: visual.size,
      child: Stack(
        children: [
          Container(
            width: visual.size,
            height: visual.size,
            decoration: BoxDecoration(
              color: colors.layerCard,
              shape: BoxShape.circle,
            ),
          ),
          ClipOval(
            child: SvgPicture.asset(
              context.asset(defaultMask),
              width: visual.size,
              height: visual.size,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            left: visual.diamondLeft,
            top: visual.diamondTop,
            width: visual.diamondBox,
            height: visual.diamondBox,
            child: Center(
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  key: diamondKey,
                  width: visual.diamondSize,
                  height: visual.diamondSize,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(visual.diamondRadius),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 网络头像：按 URL 后缀分流 SVG / 位图，失败回退默认插画
  Widget _buildNetworkAvatar(
    BuildContext context,
    MSXAvatarVisual visual,
    MSXColors colors,
  ) {
    final url = imageUrl!;
    final fallback = _buildDefaultIllustration(context, visual, colors);
    final Widget image;
    if (url.toLowerCase().endsWith('.svg')) {
      image = SvgPicture.network(
        url,
        width: visual.size,
        height: visual.size,
        fit: BoxFit.cover,
        placeholderBuilder: (_) => fallback,
        errorBuilder: (_, __, ___) => fallback,
      );
    } else {
      image = CachedNetworkImage(
        imageUrl: url,
        cacheKey: url,
        width: visual.size,
        height: visual.size,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      );
    }

    return SizedBox(
      key: imageKey,
      width: visual.size,
      height: visual.size,
      child: ClipOval(child: image),
    );
  }
}
