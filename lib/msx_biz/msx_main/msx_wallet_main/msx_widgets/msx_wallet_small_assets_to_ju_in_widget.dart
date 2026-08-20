import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

/// 小币种兑换ju入口
class MSXWalletSmallAssetsToJuInWidget extends StatelessWidget {
  const MSXWalletSmallAssetsToJuInWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,properties: {
          MSXCommonEvent.pageId.name : 'asset_spot',
          MSXCommonEvent.objId.name : 'convert_small_asset_entrance',
        });
        context.push(MSXWalletMainRouters.walletSmallAssetsToJuPagePath);
      },
      child: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.cvColors().borderSubtle, width: 0.5),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxHomeVajraPlaceholder),
                width: 24,
                height: 24,
                fit: BoxFit.fill),
            const SizedBox(width: 12),
            Expanded(
                child: Text(context.l10n().wallet_small_assets_to_ju,
                    style: context.cvColors().textFirst.s12W500)),
            SvgPicture.asset(context.assetNoDark(MsximageAsset.assetSvgMsxWalletsIconArrowRight),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcATop)),
          ],
        ),
      ),
    );
  }
}
