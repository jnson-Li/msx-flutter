import 'package:cached_network_image/cached_network_image.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../../msx_manager/msx_user_info_manager.dart';

/// 用户头像 Widget
/// 支持网络图片加载、缓存、错误处理和默认头像显示
class MSXUserHeadWidget extends StatelessWidget {
  /// 头像 URL
  final String? imageUrl;
  
  /// 头像大小
  final double size;
  
  /// 是否显示为圆形
  final bool isCircle;
  
  /// 自定义圆角半径（当 isCircle 为 false 时生效）
  final BorderRadius? borderRadius;
  
  /// 自定义占位符
  final Widget? placeholder;
  
  /// 自定义错误显示
  final Widget? errorWidget;
  
  /// 点击回调
  final VoidCallback? onTap;

  /// 边框宽度
  final double? borderWidth;

  /// 边框颜色
  final Color? borderColor;

  const MSXUserHeadWidget({
    Key? key,
    this.imageUrl,
    this.size = 48.0,
    this.isCircle = true,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
    this.onTap,
    this.borderWidth,
    this.borderColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget avatarWidget = _buildAvatarContent(context);
    
    // 添加边框
    if (borderWidth != null && borderWidth! > 0) {
      avatarWidget = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isCircle ? null : _getBorderRadius(),
          border: Border.all(
            width: borderWidth ?? 0,
            color: borderColor ?? Colors.transparent,
          ),
        ),
        child: ClipRRect(
          borderRadius: _getClipBorderRadius(),
          child: avatarWidget,
        ),
      );
    }
    
    // 添加点击事件
    if (onTap != null) {
      avatarWidget = InkWell(
        onTap: onTap,
        borderRadius: _getClipBorderRadius(),
        child: avatarWidget,
      );
    }
    
    return avatarWidget;
  }
  
  /// 获取边框圆角
  BorderRadius? _getBorderRadius() {
    if (isCircle) return null;
    return borderRadius ?? BorderRadius.circular(4);
  }
  
  /// 获取裁剪圆角
  BorderRadius _getClipBorderRadius() {
    if (isCircle) {
      return BorderRadius.circular(size / 2);
    }
    return borderRadius ?? BorderRadius.circular(4);
  }
  
  Widget _buildAvatarContent(BuildContext context) {
    // 如果没有网络图片URL，直接显示默认头像
    if (imageUrl == null || imageUrl!.isEmpty) {
      return _buildDefaultAvatar(context);
    }
    
    // 判断是否为 SVG 格式
    if (imageUrl!.toLowerCase().endsWith('.svg')) {
      return _buildSvgAvatar(context);
    }
    
    // 普通图片格式
    return _buildNetworkAvatar(context);
  }
  
  /// 构建网络图片头像
  Widget _buildNetworkAvatar(BuildContext context) {
    Widget content = CachedNetworkImage(
      imageUrl: imageUrl!,
      cacheKey: imageUrl,
      width: size,
      height: size,
      fit: BoxFit.fill,
      placeholder: (context, url) => _buildDefaultAvatar(context),
      errorWidget: (context, url, error) => _buildErrorWidget(context),
    );
    
    return ClipRRect(
      borderRadius: _getClipBorderRadius(),
      child: content,
    );
  }
  
  /// 构建 SVG 网络头像
  Widget _buildSvgAvatar(BuildContext context) {
    Widget content = SvgPicture.network(
      imageUrl!,
      width: size,
      height: size,
      fit: BoxFit.cover,
      placeholderBuilder: (context) => _buildDefaultAvatar(context),
      errorBuilder: (context, url, error) => _buildErrorWidget(context),
    );
    
    return ClipRRect(
      borderRadius: _getClipBorderRadius(),
      child: content,
    );
  }
  
  /// 默认头像
  Widget _buildDefaultAvatar(BuildContext context) {
    Widget content = SvgPicture.asset(
      context.asset(MsximageAsset.assetSvgMsxUserHeadDefault),
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
            context.cvColors().textSecond, BlendMode.dstIn),
    );

    return ClipRRect(
      borderRadius: _getClipBorderRadius(),
      child: content,
    );
  }

  /// 占位符
  // Widget _buildPlaceholder(BuildContext context) {
  //   if (placeholder != null) {
  //     return placeholder!;
  //   }
  //   Widget content = SvgPicture.asset(
  //     context.asset(MsximageAsset.assetSvgMsxUserHeadDefault),
  //     width: size,
  //     height: size,
  //     colorFilter: ColorFilter.mode(
  //           context.cvColors().textSecond, BlendMode.dstIn),
  //   );
    
  //   return ClipRRect(
  //     borderRadius: _getClipBorderRadius(),
  //     child: content,
  //   );
  // }
  
  Widget _buildErrorWidget(BuildContext context) {
    if (errorWidget != null) {
      return errorWidget!;
    }
    
    return _buildDefaultAvatar(context);
  }
}

/// 用户头像工厂类
class MSXUserHeadFactory {
  
  /// 创建自定义尺寸头像
  static Widget custom({
    required double size,
    String? imageUrl,
    bool isCircle = true,
    VoidCallback? onTap,
    Widget? placeholder,
    Widget? errorWidget,
    Color? borderColor,
    double? borderWidth,
    BorderRadius? borderRadius,
  }) {
    return MSXUserHeadWidget(
      imageUrl: imageUrl,
      size: size,
      isCircle: isCircle,
      onTap: onTap,
      placeholder: placeholder,
      errorWidget: errorWidget,
      borderColor: borderColor,
      borderWidth: borderWidth,
      borderRadius: borderRadius,
    );
  }
  
  /// 创建圆角矩形头像
  static Widget rounded({
    String? imageUrl,
    double size = 48.0,
    double radius = 8.0,
    VoidCallback? onTap,
    Color? borderColor,
    double? borderWidth,
  }) {
    return MSXUserHeadWidget(
      imageUrl: imageUrl,
      size: size,
      isCircle: false,
      borderRadius: BorderRadius.circular(radius),
      onTap: onTap,
      borderColor: borderColor,
      borderWidth: borderWidth,
    );
  }
  
  /// 创建方形头像
  static Widget square({
    String? imageUrl,
    double size = 48.0,
    VoidCallback? onTap,
    Color? borderColor,
    double? borderWidth,
  }) {
    return MSXUserHeadWidget(
      imageUrl: imageUrl,
      size: size,
      isCircle: false,
      borderRadius: BorderRadius.zero,
      onTap: onTap,
      borderColor: borderColor,
      borderWidth: borderWidth,
    );
  }
}