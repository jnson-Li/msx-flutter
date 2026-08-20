import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart';

class MSXSafetyCoinItemWidget extends StatefulWidget {
  final bool showRigtIcon;
  final MSXSafetyCoinListData? model;
  final String? walletAddress;
  final ChainInfo? chainInfo;

  MSXSafetyCoinItemWidget({this.showRigtIcon = false, this.model, this.walletAddress, this.chainInfo});

  @override
  State<StatefulWidget> createState() {
    return MSX_CryptoItemState();
  }
}

class MSX_CryptoItemState extends State<MSXSafetyCoinItemWidget> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64.0,
      child: Row(
        children: [
          MSXRoundedNetworkImage(
            context: context,
            imageUrl: widget.model?.icon ?? "",
            width: 32,
            height: 32,
          ),
          const SizedBox(
            width: 12,
          ),
          Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.model?.currency ?? "--",
                  style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  widget.model?.chain ?? "--",
                  style: context.font11().copyWith(color: context.cvColors().textSecond),
                )
              ]),
          Spacer(),
          Text(
            MSXNumberUtils.commonFormatNumber(input:widget.model?.amount,decimalDigits: 8),
            style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
          ),
          // SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeAdd))
        ],
      ),
    );
  }
}
