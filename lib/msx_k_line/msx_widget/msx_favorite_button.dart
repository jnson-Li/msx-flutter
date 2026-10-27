import 'package:flutter/material.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/svg.dart';
import '../../msx_common/msx_context_extension.dart';
class MSXFavoriteButton extends StatefulWidget {
  final bool isFavorite;
  final GestureTapCallback? onTap;
  final double? imageWithHeight; // 图片宽高
  final EdgeInsetsGeometry? margin; //间距
  const MSXFavoriteButton({super.key, required this.isFavorite, this.imageWithHeight,this.margin,this.onTap});

  @override
  State<MSXFavoriteButton> createState() => MSX_FavoriteButtonState();
}

class MSX_FavoriteButtonState extends State<MSXFavoriteButton> {

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final imagePath = widget.isFavorite ?  MsximageAsset.assetSvgMsxQuotaFavStarFill : MsximageAsset.assetSvgMsxQuotaFavStar ;
    // 已收藏使用规范星标色（#FDB022），与 Figma favorite-fill 一致，不再套用品牌绿
    final color = widget.isFavorite ? context.cvColors().star : context.cvColors().textFirst;
    final margin = widget.margin ??   const EdgeInsets.symmetric(horizontal: 12);
    double wh = widget.imageWithHeight ?? 24;
    return InkWell(
      onTap: widget.onTap,
      child: Container(
        margin: margin,
        child:  SvgPicture.asset(
          context.assetNoDark(imagePath),
          width: wh,
          height: wh,
          colorFilter: ColorFilter.mode(color, BlendMode.srcATop,
          ),
        )
      ),
    );
  }
}
