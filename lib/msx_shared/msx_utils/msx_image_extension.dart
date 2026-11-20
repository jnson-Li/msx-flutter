
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

extension MSXImageExtension on BuildContext {

   Widget walletOrderHistoryImage() {
      return SvgPicture.asset(
        asset(MsximageAsset.assetSvgMsxWalletsOrderHistory, noDark: true),
        colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
        width: 20,
        height: 20,
      );
  }

   Widget walletTransferImage({bool? isEnable = true, double? height = 20, double? width = 20}) {
     return SvgPicture.asset(
         height: height,
         width: width,
         asset(MsximageAsset.assetSvgMsxIconsTransferIcon, noDark: true),
         colorFilter: ColorFilter.mode(isEnable == true ? cvColors().textFirst : cvColors().textDisable , BlendMode.srcIn));
   }

   Widget walletArrowRightImage() {
     return SvgPicture.asset(
       asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight, noDark: true),
       colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
     );
   }

   Widget wallet45DayEscortImage() {
     return SvgPicture.asset(
       height: 24,
       width: 24,
       asset(MsximageAsset.assetSvgMsxEscort, noDark: true),
       colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
     );
   }

   Widget walletInternalTransferImage() {
     return SvgPicture.asset(
       height: 24,
       width: 24,
       asset(MsximageAsset.assetSvgMsxIconsWalletInternaltransfer, noDark: true),
       colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
     );
   }

   Widget walletWithdrawImage({double? height = 24,double? width = 24}) {
     return SvgPicture.asset(
       height: height,
       width: width,
       asset(MsximageAsset.assetSvgMsxWalletsWalletWithdraw, noDark: true),
       colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
     );
   }

   Widget walletFilterImage({double? height = 16,double? width = 16}) {
     return SvgPicture.asset(
       height: height,
       width: width,
       asset(MsximageAsset.assetSvgMsxWalletsWalletFilter, noDark: true),
       // colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
     );
   }
   Widget walletDropDownImage({double? height = 12,double? width = 12}) {
     return SvgPicture.asset(
       height: height,
       width: width,
       asset(MsximageAsset.assetSvgMsxWalletsDropDown, noDark: true),
       colorFilter: ColorFilter.mode(cvColors().textFirst, BlendMode.srcIn),
     );
   }

   Widget walletTipImg({double? height = 12,double? width = 12,Color? color}) {
     return SvgPicture.asset(
       height: height,
       width: width,
       assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletTip),
       colorFilter: ColorFilter.mode(
         color != null ? color : cvColors().textFirst,
         BlendMode.srcATop,
       )
     );
   }
   Widget walletSelectUserImg({double? height = 20,double? width = 20}) {
     return SvgPicture.asset(
         height: height,
         width: width,
         assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletContacts),
         // colorFilter: ColorFilter.mode(
         //   cvColors().textThird,
         //   BlendMode.srcATop,
         // )
     );
   }
   Widget walletScanCodeImg({double? height = 20,double? width = 20}) {
     return SvgPicture.asset(
       height: height,
       width: width,
       assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletScancode),
       // colorFilter: ColorFilter.mode(
       //   cvColors().textThird,
       //   BlendMode.srcATop,
       // )
     );
   }
}

