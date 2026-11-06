import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXRoundedNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final double width;
  final double height;
  final double borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BuildContext context;
  final bool hasBorder;
  final Color borderColor;
  final double borderWidth;

  const MSXRoundedNetworkImage({
    super.key,
    required this.context,
    required this.imageUrl,
    this.width = 20,
    this.height = 20,
    this.borderRadius = 100,
    this.placeholder,
    this.errorWidget,
    this.hasBorder = false,
    this.borderColor = const Color(0xFFE7e7e7),
    this.borderWidth = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: hasBorder
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor,
                width: borderWidth,
              ),
            )
          : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: imageUrl == null || imageUrl!.isEmpty
            ? _buildPlaceholder()
            : imageUrl!.endsWith(".svg")
                ? SvgPicture.network(imageUrl!,
                    width: width,
                    height: height,
                    fit: BoxFit.cover,
                    placeholderBuilder: (context) => _buildPlaceholder())
                : isNetImg()
                    ? CachedNetworkImage(
                        imageUrl: imageUrl!,
                        width: width,
                        height: height,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => _buildPlaceholder(),
                        errorWidget: (context, url, error) =>
                            _buildErrorWidget(),
                      )
                    : Image.asset(
                        imageUrl!,
                        width: width,
                        height: height,
                      ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: context.cvColors().bgSecond,
      // child: placeholder ?? Icon(Icons.image, color: context.cvColors().bgSecond),
      child: placeholder ??
          SvgPicture.asset(
            width: width,
            height: height,
            context.asset(MsximageAsset.assetSvgMsxWalletsWeb3EmptyIcon,
                noDark: true),
            // colorFilter: ColorFilter.mode(context.cvColors().bgSecond, BlendMode.srcATop),
          ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: width,
      height: height,
      color: context.cvColors().bgSecond,
      child: errorWidget ??
          Icon(Icons.broken_image, color: context.cvColors().bgSecond),
    );
  }

  bool isNetImg() {
    return imageUrl!.toLowerCase().startsWith("http") ||
        imageUrl!.toLowerCase().startsWith("https");
  }
}
