import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';

/// 启动屏与注册引导共用的 SVG 品牌图，保持原 Logo 宽度并按新画布比例显示。
/// 由父布局居中，不再通过旧 PNG 的像素裁剪或位移补偿图形位置。
class MSXAppLogoName extends StatelessWidget {
  const MSXAppLogoName({super.key, this.darkBackground = false});

  final bool darkBackground;
  static const double width = 137;
  static const double height = width * 42 / 124;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        darkBackground
            ? ImagesLogoAsset.assetSvgMsxUserAppLogoNameDark
            : ImagesLogoAsset.assetSvgMsxUserAppLogoName,
        width: width,
        height: height,
        fit: BoxFit.contain,
        alignment: Alignment.center,
      );
}
