import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 麦点封面图：统一圆角、占位底色与加载失败兜底，保持列表比例稳定
class MSXNewsPointCoverImage extends StatelessWidget {
  final String? url;
  final double width;
  final double height;
  final double radius;

  const MSXNewsPointCoverImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final placeholder = Container(
      width: width,
      height: height,
      color: colors.bgSecond,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: colors.textThird, size: 24),
    );
    final imageUrl = url;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: imageUrl == null || imageUrl.isEmpty
          ? placeholder
          : CachedNetworkImage(
              imageUrl: imageUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              // 按显示尺寸解码，避免大图占用内存
              memCacheWidth: (width * dpr).round(),
              placeholder: (_, __) => placeholder,
              errorWidget: (_, __, ___) => placeholder,
            ),
    );
  }
}
