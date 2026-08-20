import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXSafetyAssetLogo extends StatelessWidget {
  const MSXSafetyAssetLogo(
      {super.key,
       this.imgBgWidth = 120,
       this.imgBgHeight = 120,
       this.imgWidth = 27,
        this.isUnableImg = false,
       this.imgHeight = 33});

  final double imgBgWidth;
  final double imgBgHeight;
  final double imgWidth;
  final double imgHeight;
  final bool isUnableImg;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Image.asset(
          isUnableImg ? MsximageAsset.assetPngMsxWalletsSafetyAssetLogoUnableBg :  MsximageAsset.assetPngMsxWalletsSafetyAssetLogoBg,
          width: imgBgWidth,
          height: imgBgHeight,
        ),
        // SvgPicture.asset(
        //   context.asset(isUnableImg ? MsximageAsset.assetSvgMsxWalletsSafetyAssetLogoUnable : MsximageAsset.assetSvgMsxWalletsSafetyAssetLogo,noDark: true),
        //   width: imgWidth,
        //   height: imgHeight,
        // )
      ],
    );
  }
}
