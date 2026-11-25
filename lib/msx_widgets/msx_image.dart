import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

// 基于这个 库的二次封装 https://pub.dev/packages/cached_network_image
// 自定义背景和圆角
// NetWorkImage(
//   imageUrl: "http://via.placeholder.com/200x150",
//   imageBuilder: (context, imageProvider) => Container(
//     decoration: BoxDecoration(
//       image: DecorationImage(
//           image: imageProvider,
//           fit: BoxFit.cover,
//           colorFilter:
//               ColorFilter.mode(Colors.red, BlendMode.colorBurn)),
//     ),
//   ),
//   placeholder: (context, url) => CircularProgressIndicator(),
// ),

class MSXJCNetWorkImage extends StatelessWidget {
  final String imageUrl;
  final Widget? placeholderWidget;
  final BoxFit? fit;
  final bool? isCircle;

  /// 圆角半径（像素）
  /// 如果设置了此参数，将在图片上应用圆角，无需外层 ClipRRect
  final double? borderRadius;

  /// 是否启用内存优化（默认启用）
  /// 启用后会限制图片在内存中的尺寸，减少内存占用
  final bool enableMemoryOptimization;

  /// 内存缓存的最大宽度（像素）
  /// 如果为 null 且 enableMemoryOptimization 为 true，则根据屏幕宽度自动计算
  final int? memCacheWidth;

  /// 内存缓存的最大高度（像素）
  /// 如果为 null 且 enableMemoryOptimization 为 true，则根据屏幕高度自动计算
  final int? memCacheHeight;

  /// 下载图片的最大宽度（像素）
  /// 如果后端支持动态裁剪，可以设置此参数减少下载体积
  final int? maxWidth;

  /// 下载图片的最大高度（像素）
  /// 如果后端支持动态裁剪，可以设置此参数减少下载体积
  final int? maxHeight;

  const MSXJCNetWorkImage(
    this.imageUrl, {
    Key? key,
    this.placeholderWidget,
    this.fit,
    this.isCircle,
    this.borderRadius,
    this.enableMemoryOptimization = false,
    this.memCacheWidth,
    this.memCacheHeight,
    this.maxWidth,
    this.maxHeight,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget imageWidget = _buildImage(context);

    if (isCircle == true) {
      return ClipOval(
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  _buildImage(BuildContext context) {
    bool isSvg = imageUrl.endsWith('.svg');
    if (isSvg) {
      return SvgPicture.network(
        imageUrl,
        fit: fit ?? BoxFit.cover,
        placeholderBuilder: (context) {
          return placeholderWidget ??
              Container(
                color: context.cvColors().bgFirst,
              );
        },
      );
    }

    // 计算内存缓存尺寸
    int? finalMemCacheWidth = memCacheWidth;
    int? finalMemCacheHeight = memCacheHeight;

    if (enableMemoryOptimization) {
      final MediaQueryData mediaQuery = MediaQuery.of(context);
      final double devicePixelRatio = mediaQuery.devicePixelRatio;
      final double screenWidth = mediaQuery.size.width;
      final double screenHeight = mediaQuery.size.height;

      // 如果没有手动指定，则根据屏幕尺寸自动计算
      finalMemCacheWidth ??= (screenWidth * devicePixelRatio * 2).round().clamp(400, 2400);
      finalMemCacheHeight ??= (screenHeight * devicePixelRatio * 2).round().clamp(400, 2400);
    }

    // 如果设置了 borderRadius，使用 Container + DecorationImage 处理圆角（性能更好）
    if (borderRadius != null && borderRadius! > 0) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        maxWidthDiskCache: maxWidth,
        maxHeightDiskCache: maxHeight,
        memCacheWidth: enableMemoryOptimization ? finalMemCacheWidth : null,
        memCacheHeight: enableMemoryOptimization ? finalMemCacheHeight : null,
        imageBuilder: (context, imageProvider) {
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius!),
              image: DecorationImage(
                image: imageProvider,
                fit: fit ?? BoxFit.cover,
              ),
            ),
          );
        },
        placeholder: ((context, url) {
          return placeholderWidget ??
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius!),
                  color: context.cvColors().bgFirst,
                ),
              );
        }),
        errorWidget: (context, url, error) =>
            placeholderWidget ??
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius!),
                color: context.cvColors().bgFirst,
              ),
            ),
      );
    }

    // 没有圆角时使用默认方式
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit ?? BoxFit.cover,
      maxWidthDiskCache: maxWidth,
      maxHeightDiskCache: maxHeight,
      memCacheWidth: enableMemoryOptimization ? finalMemCacheWidth : null,
      memCacheHeight: enableMemoryOptimization ? finalMemCacheHeight : null,
      placeholder: ((context, url) {
        return placeholderWidget ??
            Container(
              color: context.cvColors().bgFirst,
            );
      }),
      errorWidget: (context, url, error) =>
          placeholderWidget ??
          Container(
            color: context.cvColors().bgFirst,
          ),
    );
  }
}

Future<ui.Image> loadImage(String url) async {
  Completer<ui.Image> completer = Completer<ui.Image>();
  ImageStreamListener? listener;
  ImageStream stream = CachedNetworkImageProvider(url).resolve(ImageConfiguration.empty);
  listener = ImageStreamListener((ImageInfo frame, bool sync) {
    final ui.Image image = frame.image;
    completer.complete(image);
    if (listener != null) {
      stream.removeListener(listener);
    }
  },
  );
  stream.addListener(listener);
  return completer.future;
}

Future<Uint8List?> downloadImageBytes(String url) async {
  var uiImage = await loadImage(url);
  var pngBytes = await uiImage.toByteData(format: ui.ImageByteFormat.png);
  if (pngBytes != null) {
    return pngBytes.buffer.asUint8List();
  }
  return null;
}
